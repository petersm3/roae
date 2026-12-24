# Citations and Prior Literature

> **How to read this file.** Each entry below states what we now read its source to say. Most entries end with a bracket that says how the source was consulted: some sources were read in full, some in part, some are known to us only through another author's account, and a few are marked as unread or not obtained. Entries were re-read, corrected and narrowed over time, and that record is kept, not hidden: the dates that those brackets and the short "Added" notes used to carry are in the [appendix](#appendix--consultation-and-revision-record-by-anchor) at the end of this file; where an entry's wording was corrected, the entry may carry an undated pointer such as `(corrected; [CORRECTIONS](CORRECTIONS.md) CX-…)`, and the entry or entries of [CORRECTIONS.md](CORRECTIONS.md) that it names hold the date and the old words; and the git history of this file holds every earlier wording. Some older dated notes in the entries have not been moved yet.

This document lists prior published work on the mathematical structure of the King Wen sequence and the methodological/algorithmic sources underlying ROAE's computations. Its purpose is to be honest about what is **independently verified** here versus what is **novel to ROAE**.

> **Disclaimer.** This list is **not exhaustive**. Scholarship on the I Ching spans three millennia, multiple languages (primarily Chinese, with significant secondary literature in Japanese, English, German, and French), and several fields (sinology, combinatorics, philosophy, comparative religion, mathematical recreation, psychedelic studies). Omissions are unintentional. **If you are aware of prior work not cited here, or see a claim below that should be updated or corrected, please submit a pull request** against this repository (`petersm3/roae`) with the proposed addition or correction. Opening an issue is also fine for cases where you'd like to discuss before editing. Additions and clarifications are welcome and will be incorporated; pull requests make it easiest to track attribution of the contribution back to the submitter.

> **Anchors (cross-doc linking).** Every bibliographic entry in this file carries an HTML anchor of the form `id="lastnameYYYY"` (e.g. `#cook2006`, `#goldenberg1975`) so other Markdown docs in this repo can deep-link to it. GitHub-flavored Markdown does not support `{#id}`, so plain `<a id>` tags are used. Multi-author works hyphenate the first two surnames (`#mckenna-mckenna1975`); same-author-same-year collisions take a topic suffix (`#schulz1990-motifs`). Added per task #227.

---

## Prior observations about King Wen mathematical structure

### C1 — pair structure (reverse / inverse / complement pairs)

The pairing of the 64 hexagrams into 32 consecutive reverse-or-complement pairs is a **classical observation**, not novel to any modern author. It appears in the earliest layers of I Ching commentary (the *Yi Zhuan* or "Ten Wings," traditionally attributed to Confucius, ~5th–3rd c. BCE, though modern dating is later). The explicit modern formulation is given in:

- **Wilhelm, Richard and Baynes, Cary F. (trans.)** (1967). *The I Ching or Book of Changes*. 3rd edition, Princeton University Press / Bollingen Series. The pairing convention is used throughout. ISBN 978-0-691-09750-3. [Open Library](https://openlibrary.org/isbn/9780691097503)
- **Cook, Richard S.** (2006). *Classical Chinese Combinatorics: Derivation of the Book of Changes Hexagram Sequence* (周易卦序詮解 Zhouyi Guaxu Quanjie). STEDT Monograph Series Vol. 5, University of California, Berkeley, 656 pages. ISBN 978-0944613443. [Open Library](https://openlibrary.org/isbn/9780944613443) Cook's monograph is the most rigorous academic treatment; it derives the full hexagram sequence from combinatorial principles and situates the pair structure within broader classification of binary sequences. **Preview pages (front cover, abstract, TOC, introduction, acknowledgments — 19 pages total)** available online at the author's UC Berkeley page: [linguistics.berkeley.edu/~rscook/images/CCCprev/CCCprev.html](https://linguistics.berkeley.edu/~rscook/images/CCCprev/CCCprev.html). The full 656-page monograph is print-only as of 2026-05; library copies via OCLC 77009740 or purchase formerly via the STEDT Web Store at lulu.com/stedt (dead link as of 2026-07-04; [archived copy](https://web.archive.org/web/20230329134852/https://www.lulu.com/stedt), snapshot 2023-03-29, verified resolving 2026-08-01) (ISBN 0-944613-44-6).

<a id="kongyingda"></a>
- **Kong Yingda 孔穎達** (574–648). *Zhouyi zhengyi* 周易正義 (in the *Shisanjing zhushu* 十三經注疏, Zhonghua Shuju edition, 1980). **The classical formulation of C1**: his subcommentary on the [Xugua](#xugua) states the received order's pairing principle — the hexagrams run two-by-two, each pair related to its partner by reversal or, where the reversal is symmetric, by complement — the Tang-dynasty source every modern statement of the pairing rule descends from or independently rediscovers. The concept has still earlier attestation lineage (Yu Fan 虞翻, 164–233, whose pangtong/fandui pair relations transmit via Li Dingzuo's *Zhouyi jijie*; and — argued, not shown — three reversal pairs of received neighbours (#7·8, #9·10, #63·64) that [Li Xueqin 2003](#lixueqin2003) reads out of six numeral hexagrams on two late-Western-Zhou pottery paddles; those objects carry no complement pair, so only the reversal half of the rule is even arguably that old), but Kong Yingda's is the explicit formulation.
  **Measured 2026-08-16, and it sharpens what the rule is worth.** His 非覆即變 — reversal, falling
  back to complement where a hexagram is reversal-symmetric — reproduces King Wen's adjacent-pair
  structure **64/64**. Every **complete** alternative pairing rule tested scores 12–16/64; bare reversal, the
  rule C1 completes, scores 56/64 (`RULE_REV_ALONE`) and is not a rival. The tested rules include one built from
  a **structurally indistinguishable rival group built from operations the tradition itself supplies**:
  complement together with the within-hexagram exchange of upper and lower trigram — [Yu Fan](#yufan)'s
  旁通 and 兩象易 — generates 20 orbits with the *same* size profile as ⟨complement,
  reversal⟩ (8 of size 2, 12 of size 4), and **at the group level** King Wen respects it only 24/64. No source cited here
  assembles those two operations into this group; the group is our assembly, its generators are not.
  ⚠ **[CORRECTED 2026-09-24 (Q-760) — this sentence attributed the rival group to [Jiao Xun](#jiaoxun)'s
  八卦相錯. His own entry below records that 八卦相錯 is a different operation, an exchange of lower
  trigrams between two hexagrams, which he distinguishes from 虞翻's 兩象易; `--check-classical-groups`
  implements the one-hexagram swap. The 20 orbits, the size profile and the 24/64 are unchanged. Adjudicated
  by Fable (Codex V3A-061#2).]** ⚠ **[SCOPED 2026-09-24 (Q-764) — the first sentence of this measurement
  said every alternative pairing rule tested falls in the 12–16/64 band. Bare reversal does not: it scores
  56/64, because with no fallback it leaves exactly the eight self-reverse hexagrams unpaired (64 − 8).
  The universal was scoped to *complete* rules in [VERIFY.md](VERIFY.md) on 2026-09-01 (prose batch P10)
  and in [KING_WEN_PROVENANCE.md](KING_WEN_PROVENANCE.md) on 2026-09-02 (P60), but not here; `python3 verify.py
  --check-classical-groups` prints `RULE_REV_ALONE=56/64`. See documentation/CORRECTIONS.md.]** Exactly, not by sampling:
  **70 of 3.845×10⁴⁶ involutions score 64/64, and all 70 are Kong Yingda's rule up to a vacuous
  relabelling** on the degenerate hexagrams. So the pairing rule is not *a* symmetry that happens to
  fit — it is **the** rule, against a rival assembled here from generators the tradition supplied (the group is our assembly, as the entry above says) (corrected; [CORRECTIONS](CORRECTIONS.md) CX-35T-L).
  Reproduce with `python3 verify.py --check-classical-groups`. Added 2026-07-30 (constraint-provenance audit; the repo previously carried no Kong Yingda citation anywhere). *Cited here at attribution level — the paraphrase above states the rule; the wording, 今驗六十四卦，二二相耦，非覆即變, is taken from online transcriptions and has not been checked against the 1980 print.* (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)

<a id="lixueqin2003"></a>
- **Li Xueqin 李学勤** (2003). "Xin faxian Xi Zhou shishu de yanjiu" 新发现西周筮数的研究 [A study of the newly
  discovered Western Zhou divination numbers]. *Zhouyi yanjiu* 周易研究 2003(5): 3–7. Reads the numeral groups on
  two pottery paddles (陶拍) surface-collected (采集) in a 2001 survey at a Western-Zhou kiln site north of 西仁村,
  長安, Shaanxi. The primary report is 曹玮,〈陶拍上的数字卦研究〉,《文物》2002(11): 65–71, which records that the site
  「被现代砖厂破坏」 (had been destroyed by a modern brick works), that the date is typological, from co-collected
  sherds — 「从而可以断定这四件陶拍的时代下限不晚于西周晚期」, a terminus, not a date for the paddles themselves —
  and that the numerals were incised **before firing**, 「陶文都是烧制前刻上去的」: the one fact that ties the
  numerals to the paddles' own date. Under the odd = yang / even = yin convention, with 六 and 八 both yin, the
  groups give 師·比·小畜·履 (#7–10; the last numeral of #10 is restored — 「最末一组最下面的一字原缺，但看残损的大小
  只能补以“一”字」) and 既濟·未濟 (#63–64): three reversal pairs, each a pair of received neighbours. Li *argues* —
  「不难推想当时所用《周易》的卦序大同于今传本卦序」 — that a sequence broadly agreeing with the received one was in
  use, and calls his mechanism (one genuine cast, the rest 「依《周易》续配」) a 揣想; **his abstract states the result
  as proof (「是西周存在《周易》经文的证明」), his body does not, and this project follows the body.** Concurred on the
  reading by 廖名春 (〈长安西仁村陶拍数字卦解读〉, same issue, pp. 8–13), who rejects 曹玮's 卦變 reading
  (「卦变说是说不通的」) and Li's mechanism in favour of copying from a *Zhouyi*-type divination manual; accepted with
  "perhaps" by [Shaughnessy 2022](#shaughnessy2022) (pp. 450–452); the objects' *function* — record, or divination
  spindle — is raised as a question by Bréard & Cook 2020 (*Archive for History of Exact Sciences* 74: 313–343,
  p. 321), who do not engage the reading. **The paddles attest reversal pairing of received neighbours; no
  complement pair is on them (既濟/未濟 is at once the reversal and the complement of its partner, so it
  discriminates nothing), and 非覆即變 as a rule is therefore not attested there.** Cited only for the earliest
  *argued* end of C1's pedigree; no count in this project depends on it. *(Added 2026-09-05; until then the entry
  above named the paper with no entry of its own to point to.)* [read in full
  from the journal's CNKI text layer, which drops Arabic numerals; 曹玮 2002 and 廖名春 2003 read in full
  from the same kind of layer; quotations follow the journals' simplified-character text]

**Status in ROAE:** ROAE independently encodes this rule as constraint C1 and uses it as the starting point of the enumeration. Not novel to ROAE.

### C2 — absence of 5-line transitions

The observation that consecutive hexagrams in the King Wen sequence **never differ by exactly five lines** is attributed to Terence McKenna.

<a id="mamingzong2023"></a>
Ma, M. 马明宗 (2023). *Chutu wenxian yu Yixue yanjiu* 出土文献与易学研究 [A study on *Yi* based on
newly discovered documents] [Doctoral dissertation, Zhejiang University; supervisors 曹锦炎 and
夏含夷 (E. L. Shaughnessy)]. Ch. 伍 §三, "从楚帛书甲乙篇谈《周易》上下经的布局", pp. 288–295.
  Proposes that the received text's unequal halves — 30 上经 / 34 下经 — are a **deliberate departure
  from an even 32/32**: one 非覆即变 pair moved from the upper to the lower canon 「为了附和"阳胜阴"的
  理论」, by analogy with the 楚帛书's long inverted 甲篇 / short upright 乙篇 and with the 德经-longer-
  than-道经 layouts of the 北大简 and 马王堆 《老子》; 「《周易》上下经的篇幅的不等，实际是出于人为的有意
  编排」 (p. 288). Ties the 坎离 / 既济未济 endings to the N–S axis of the 清华简《筮法》卦位图. A
  philological hypothesis — no count, no constraint, no test; relevant to the 18:18 / 30:34 two-part
  division discussed under [#hacker-moore2003](#hacker-moore2003) as a stated *reason* for the
  asymmetry that the classical 36-unit reasoning explains only arithmetically. [ch. 伍 §三 read in
  full from the extracted text; the rest of the dissertation not read]
- **McKenna, Terence and McKenna, Dennis** (1975). *The Invisible Landscape: Mind, Hallucinogens, and the I Ching*. Seabury Press, New York (**2nd, revised and updated edition: HarperSanFrancisco/HarperCollins, 1993, 229 pp. — this is the edition carrying Peter Meyer's appendix *The Mathematics of Timewave Zero*, pp. 211–220**; subsequent printing 1994, ISBN 0-06-250635-8 / 978-0062506351; [Open Library](https://openlibrary.org/isbn/9780062506351)). The "first-order of difference" analysis appears in **Part Two, Chapter 9 ("Order in the I Ching and Order in the World")**. McKenna explicitly states "a perfect ratio of three to one; three even integers to each odd integer" and gives the count as "fourteen threes and two ones constitute sixteen instances of an odd integer occurring out of a possible sixty-four" — confirming he was using the **circular reading** (64 transitions including the wrap-around s₆₃ → s₀, which has Hamming distance 3 in King Wen). Figure 17 (Table II, "Change in the King Wen Sequence") enumerates the full difference-wave histogram pair-by-pair. In the same chapter McKenna formalizes the sequence design under three rules: (1) absolutely exclude transitions of value 5 — the **linear** restriction of this is our **C2**, but McKenna applies it circularly (all 64 transitions including the wrap), which is strictly stronger: C1–C5-valid orderings with a 5-line wrap exist (SAT-decided 2026-07-03, explicit witness in [CIRCULAR_KING_WEN.md](CIRCULAR_KING_WEN.md) §"New result"; reproduce with `python3 sat.py --witness wrap-d5`), and circular C2 would cut the space by ×1.21 (full-space d=5-wrap mass 17.4%, 2×10¹⁰ probes). Cf. [MCKENNA.md](MCKENNA.md) §"McKenna's 25/75 odd-even split"; (2) exclude transitions of value 1 except where doing so would force a value 5 — empirically measured at the d3 560T canonical 2026-06-15 (`9a968fa2…`, 10,525,271,997 records: 80.03% of C1-C5 records violate it; KW is in the 19.97% minority that obeys it). **NOT promoted to a formal C-rule** — it would be reverse-engineered from KW's specific value-1 placements without first-principles or independent-corroboration support; see MCKENNA.md for the peer-review-defensibility analysis; (3) maintain a three-to-one ratio of even to odd transitions (= our **Theorem on wrap-around parity**, since 3:1 circular is a consequence of C4 + C5 + the XOR parity identity). In the same chapter McKenna reports a computer run of more than 1.2 million random sequences that keep the pairing rule, 805 of which had the three-to-one ratio, no transition of value five and his closure property: an early random null of the pair-constrained kind, prior to this project's `--null-pair-constrained` family (see [MCKENNA.md](MCKENNA.md) §"McKenna's Monte Carlo (1971)"; read in the 1993 edition, see the edition note below). (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)
- *Status of earlier references:* The 1975 first edition (Seabury Press) is the earliest appearance of the I Ching analysis located here. The 1993 second edition is described as revised and updated and adds Peter Meyer's appendix; this project's page references are to the 1993 edition (1994 printing), and the 1975 text has not been compared with it here, so no claim is made that the Chapter 9 analysis is unchanged between the editions (Codex final review, F03-001#12). The underlying intuitions date to the McKennas' 1971 Amazonian expedition (see *True Hallucinations*, 1993, and Timewave-Zero biographical sources). No pre-1975 peer-reviewed paper or published lecture transcript on the I Ching analysis has been located via open web sources.
- Cook (2006) also presents the 5-line absence as part of the broader combinatorial analysis; independently derived within his framework.

**Status in ROAE:** ROAE encodes this as constraint C2 and re-checks it in every record of the canonical datasets (which are enumerated under C2, so the check is a consistency check, not evidence for the rule) (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37C-Y, CX-37H-L). We do not claim originality for the observation itself; ROAE's contribution is the **exhaustive null-model testing** (see §Methodology below) which shows C2 is impossible in the de Bruijn family and rare among random permutations (about 0.18% of a 10⁹ sample; [CRITIQUE.md](CRITIQUE.md)) (Codex final review, F03-001#14), and the **analytic decomposition** of why Latin-square row×col traversals satisfy C2 at 57.96% rate (believed novel; see [CRITIQUE.md](CRITIQUE.md)).

### C3 — complement distance minimization

The observation that King Wen positions complementary hexagrams (bitwise-opposites) unusually close to each other — formally, that the total positional distance $\sum_{v} |pos(v) - pos(\overline{v})| = 776$ is low (3.9th percentile, sampled — **figure flagged 2026-08-01**, see below and [SOLVE.md](SOLVE.md) §Rule 3) among orderings satisfying the other extracted constraints (C1+C2+C4+C5; scope label corrected 2026-07-22 — under the bare C1&C4 null the exact tail is 8.1%, `verify.py --check-null-g`) — is **not found in the prior published literature reviewed here**.

- Cook (2006) does not, to our first-hand reading of the monograph, present this specific property (the full scan set was read chapter by chapter; per-part notes are held privately).
- McKenna (1975) does not present it.
- No prior peer-reviewed citation is known to the author.
- <a id="barrett2019"></a>**Hilary Barrett (2019)** — the nearest prior art we have found is an informal blog post, "Complementary hexagrams and direction" (I Ching with Clarity, [onlineclarity.co.uk](https://www.onlineclarity.co.uk/answers/2019/04/05/complementary-hexagrams-and-direction/), 5 April 2019; archived [via the Wayback Machine](http://web.archive.org/web/20230312000515/https://www.onlineclarity.co.uk/answers/2019/04/05/complementary-hexagrams-and-direction/)). It observes, qualitatively, *where individual* complementary (bitwise-opposite) pairs sit relative to each other in the King Wen sequence — visualizing whether each pair "looks forward or back" for its complement — and explicitly names the largest gaps: "the greatest distance… is that between 3 and 50," the "second greatest" beginning at hexagram 5 (→ 35), and the "third-biggest" between 21 and 48. It is entirely informal ("counting complementary hexagrams instead of sheep") — no total sum, no percentile, no invariant, no bound — and does **not** anticipate the C3 total (776), its distribution, or the **C3 = 16 + 8·G** collapse (the latter a machine-checked repo theorem since 2026-07-04, `lean/C3Decomposition.lean`; see [TR-11 §10](../reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md)). (Barrett's informal ranking is also not exhaustive — the actual second-largest gap is 4↔49 at distance 45, which the post skips — underscoring its eyeball character.) Credited as the nearest-in-spirit prior art on complement *distances*; not a prior statement of any quantified ROAE C3 result. Corrections welcome. *(Scoped 2026-09-02, prose lane, from the Fable 24-lens review F02: "nearest prior art we have found" is scoped to the informal and Western literature. Within the 象數 literature this file's own [Li Shangxin 2002](#lishangxin2002) entry records an earlier and more structured observation on the same axis — the spacings between selected 錯綜卦 units read as a designed feature (3-spacings and 5-counts, five per canon) — likewise with no total, percentile, invariant or bound, and on a selected subset rather than the 32 complement pairs. The two entries no longer contradict each other; neither anticipates the C3 total, its distribution or the 16 + 8·G collapse.)*

**Status in ROAE:** We believe C3 as a specifically-quantified constraint (776 as the KW value) is an original observation. *(**Amended 2026-08-01, lens sweep:** this claim previously read "776 as the KW value; 3.9th percentile — sampled — within orderings satisfying the other constraints, C1+C2+C4+C5". The 3.9th-percentile figure is flagged — it is not supported by the population it is labelled with, and the suite's own ledger gives ≈12% at that scope; see [SOLVE.md](SOLVE.md) §Rule 3. **The novelty claim does not depend on the figure** — it is about 776 being identified and quantified as a constraint at all — but the specific percentile must not travel with it.)* If prior work exists, please notify — we will credit appropriately.

**Scope qualifier (added 2026-04-20 after d3 100T enumeration; scope label corrected 2026-07-22):** KW's C3 is low (3.9th percentile, sampled — **flagged 2026-08-01, see [SOLVE.md](SOLVE.md) §Rule 3: not supported by that population; ledger ≈12%**) *within orderings satisfying the other constraints (C1+C2+C4+C5)* — not within C1-only orderings, where the measured tail is ~6-8% (C3|C1 = exact 6.4211367496% via `verify.py --check-null-g --unpinned` — the 10⁹-sample MC via `solve.c --null-pair-constrained` measured 6.42%, consistent; exact 8.106% at C1&C4 via `verify.py --check-null-g`) — but once the full C1–C5 canonical is enumerated, **KW sits at the C3 ceiling (776), not the floor**. Minimum C3 is 424 (221 records) at 100T and 392 at the deeper 560T canonical; about **1 in 10 (~10%)** of canonical orderings tie with KW at 776 — a fraction measured over the enumerated set, not a universal constant (9.91% over the 100T sample, 10.11% over the deeper 560T sample; both correct, converging near 10% — the full ~10³⁸ space was never fully enumerated). So within the conjoint C1–C5 frame, KW's C3 value is a *jointly satisfied upper bound* that many other orderings match, not a distinguishing minimum. The low-percentile framing of C3 applies specifically to the C1+C2+C4+C5 comparison population (every constraint except C3 itself) and should not be generalized. ⚠ **[CORRECTED 2026-09-01 — a trailing clause here classified KW's C3 placement using the very percentile figure this same sentence flags as unsupported and which [SOLVE.md](SOLVE.md) §Rule 3 records as withdrawn from citation. A statistic withdrawn from citation cannot be the premise of a present-tense classification, and unlike its marked neighbours above and in §"What is original to ROAE" the clause carried no marker. It is removed; nothing it asserted is lost, because this sentence already states that KW sits at the C3 ceiling rather than the floor and that its C3 value is not a distinguishing minimum. The ledger figure at the C1+C2+C4+C5 scope is ≈12%.]** See [SOLVE.md](SOLVE.md) §Rule 3 revision and [DISTRIBUTIONAL_ANALYSIS.md](DISTRIBUTIONAL_ANALYSIS.md).

### C4 — fixed start (Qian, Kun)

The placement of the two constant hexagrams (Qian 乾, Kun 坤) first **as the opening pair** is
classically attested, independently of any modern analysis — the *pair*, not the order within it:

<a id="xugua"></a>
- **Xugua zhuan** 序卦傳 ("Sequence of the Hexagrams"), one of the Ten Wings of the *Yi Zhuan*
  commentary layer. Opens by transmitting Heaven/Earth (Qian/Kun) first — the classical warrant for
  C4's pair choice. Known through the standard commentary tradition (the [Kong Yingda](#kongyingda)
  subcommentary is the C1-relevant stratum of the same text).
- Modern documenter: **[Schulz & Cunningham (1990)](#schulz-cunningham1990)** — the crisper prior
  source for C4 (see that entry: the qian/kun "pure yang / pure yin" precedence as an "unavoidable
  priority", p. 298).

**Status in ROAE:** the **pair choice** is a classical fact, encoded as C4; not novel to ROAE. The
orientation layer (63 before 0) is **definitional — a convention this project fixed, not an
inheritance it found**; the former "Theorem 6 (forced orientation)" claim was retracted 2026-07-26
(see CLAIMS_DECIDED.md). ⚠ **[CORRECTED 2026-09-01 — this line previously described the orientation
layer as classically attested as well as definitional. The *Xugua* does not attest the WITHIN-PAIR
order: 有天地，然後萬物生焉 sequences *the pair* before the myriad things, and 天地 is a compound, not an
ordering of Heaven over Earth. What the classical record does attest is C1, the pairing rule —
孔穎達《周易正義·序卦傳疏》, 二二相耦，非覆即變, whose principle is stated in the
[Kong Yingda](#kongyingda) entry above — together with C4's *pair choice*, which is unaffected and remains classically attested. The
narrowing landed in [METHODS.md](../reports/METHODS.md) §"Constraint set" on 2026-08-30 and in
[SPECIFICATION.md](SPECIFICATION.md) §Constraints on 2026-09-01; this file missed the propagation.
[TR-9](../reports/TR9_PRICING_THE_CONSTRAINTS.md) already prices C4 at its full 6 bits (pair +
orientation), so no ledger value moves.]** *(Stub added 2026-07-30 — constraint-provenance
audit; C4 previously had no subsection here.)*

### C5 — transition-distance multiset

C5's axis (the multiset of consecutive Hamming distances) has two distinct prior-art strata,
both already cited in full elsewhere in this file; this stub is the landing point:

- **As data:** [Meyer (1998)](#meyer1998) publishes the complete cyclic line-change sequence
  (all Hamming distances including the wrap-around term) with an explicit XOR-and-popcount
  formalization — prior art for the transition multiset *as data*. The live page has gone, but the
  Internet Archive holds a 1999 capture of it at the site's old mirror address, which is what was read;
  see the [Meyer 1998](#meyer1998) entry. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)
- **As a measured statistic:** [Chan (2026)](#chan2026) published, before this project, the mean consecutive
  Hamming distance 3.35 (= 211/63) measured against random permutations — the same number ROAE's
  C5 multiset forces exactly. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)

**Status in ROAE:** the multiset is extracted from King Wen (confirmatory, not derived) and priced
as such throughout the suite; C2 ⊂ C5 (the multiset contains no 5s) is disclosed in METHODS.
*(Stub added 2026-07-30 — constraint-provenance audit; C5 previously had no subsection here.)*

### Pair structure + no-5-line + complement proximity as a *joint* constraint system

The framing of C1–C5 as a specific *joint* constraint system is ROAE-specific. Individual constraints appear in prior work; the conjunction, the budgeted enumeration under the conjunction, and the 4-boundary / pair-stability analysis are ROAE-original.

*Corrected 2026-08-07 (CX-30).* This sentence previously read "…a specific system that **narrows 10^89 orderings to ~700 million**". That is wrong by roughly **29 orders of magnitude**, and in the direction that most flatters the project. 10^89 ≈ 64! is right for the unconstrained space, but C1–C5 does **not** narrow it to ~700 million: the C1–C5 space is **estimated at 1.33×10³⁸** orientation-explicit, ≈3.3×10³⁷ after orientation-dedup ([TR-4](../reports/TR4_SIZE_OF_THE_SPACE.md); a Knuth random-probe estimate, not a proven cardinality). ⚠ **[WITHDRAWN 2026-08-24 — the ≈3.3×10³⁷ distinct-canonical figure on this line exceeds its own 31! ≈ 8.2228×10³³ ceiling by ~4,013×; see documentation/CORRECTIONS.md]** Figures in the hundreds of millions to low billions are **enumerated record counts from budgeted slices** — what the solver actually wrote to disk under a per-cell budget — not the size of the constrained space. The two are not comparable quantities, and conflating them inverts this project's central finding, which is that C1–C5 leaves a space far too large to enumerate. The "~700 million" figure itself appeared nowhere else in the corpus and had no supporting source.

### Fu Xi ordering, binary representation

<a id="leibniz1703"></a>
- **Leibniz, Gottfried Wilhelm** (1703). "Explication de l'arithmétique binaire, qui se sert des seuls caractères 0 et 1, avec des remarques sur son utilité, et sur ce qu'elle donne le sens des anciennes figures chinoises de Fohy." *Mémoires de l'Académie royale des Sciences*. Shows correspondence between Fu Xi's binary ordering and the natural binary count 0–63.
<a id="shaoyong"></a>
- **Shao Yong** (邵雍, 1011–1077 CE). *Huangji jingshi shu* (皇極經世書). Developed the circular/square binary arrangement (xiantian diagram) that Leibniz later read as binary counting. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) States, in the 觀物外篇 (transmitted in this work), the reversal-classification count of the hexagrams at two levels — 「八卦之象，不易者四，反易者二，以六卦變而成八也。重卦之象，不易者八，反易者二十八，以三十六變而成六十四也」 (四庫全書本, 卷十三; read first-hand from the 浙江大學 scan, archive.org 06071595.cn, p. 5; same wording in the 道藏本 per Li Shangxin 2007, and in the edition quoted by 謝向榮 2005 with 共…卦也 for 以…也) — i.e. 8 reversal-invariant figures plus 28 reversal pairs = 36 forms yielding the 64, with the matched trigram case 4+2=6→8. The earliest counted statement of the reversal classification we have found — see the attribution note in §"Attributed candidate rules under population test" below *(upgraded from a second-hand candidate 2026-08-29; see [CORRECTIONS.md](CORRECTIONS.md))*. He counts the classes of the set; he does not compose reversal with complementation (see [朱元昇](#zhuyuansheng)) and does not order or count orderings. *Added 2026-10-08:* a second 觀物外篇 tally (邵雍全集 vol. 3 p. 1186; 四庫 卷十三) counts the reversal pairs by yang-line total — 十有二對 / 各六對 / 各三對 — which 朱震 (漢上易傳 卦圖, c. 1130) and 張行成 (衍義 卷四) both attach to 李挺之's 變卦反對圖 and spell out member by member: 30 對 = the 28 reversal pairs with 泰否 and 既濟未濟 counted twice (張行成: 重用一卦): 12 + 6 + 6 + 3 + 3 = 30 = 28 + 2, checked against 朱震's member lists by a Python script of this project that is not in the public tree (a program check, not a formal proof). The complement-related weight classes (8陽4陰 / 8陰4陽) are tallied separately, so this is reversal alone. Whether the count is 邵雍's or his teacher 李挺之's ([李震 2020](#lizhen2020) argues the latter) we cannot settle; 邵雍's is the earliest surviving statement (the two 12th-century witnesses read from transcriptions of the 四庫本, not yet from the scan).

### Mawangdui silk-text ordering

- **Shaughnessy, Edward L.** (1996). *I Ching: The Classic of Changes* (Mawangdui Texts). Ballantine Books. ISBN 978-0345362438. [Open Library](https://openlibrary.org/isbn/9780345362438) Translation and analysis of the 168 BCE Mawangdui silk manuscripts' alternative hexagram ordering.
- **Shaughnessy, Edward L.** (2022). *The Origin and Early Development of the Zhou Changes*. Leiden: Brill (Prognostication in History 9). Open access. **The authority for the Mawangdui ordering array used by ROAE** (p. 50 + Table 11.2: eight octets by upper trigram Qian, Gen, Kan, Zhen, Kun, Dui, Li, Xun; lower trigrams cycling Qian, Kun, Gen, Dui, Kan, Li, Zhen, Xun with the octet's own trigram promoted to first).
<a id="luojianjin2017"></a>
- **Luo Jianjin 罗见今** (2017). "Mawangdui boshu Zhouyi guaxu de shuxue jiangou" 马王堆帛书周易卦序的
  数学建构 [On the mathematical structure of the hexagram order in the Mawangdui silk *Zhouyi*].
  *Gaodeng shuxue yanjiu* 高等数学研究 [Studies in College Mathematics] 20(1): 8–12.
  [doi:10.3969/j.issn.1008-1399.2017.01.003](https://doi.org/10.3969/j.issn.1008-1399.2017.01.003).
  **An earlier closed-form construction of the same Mawangdui order that this project takes from
  Shaughnessy 2022, Table 11.2.** Defines 卦位 n (1–64), 卦数 (the six-bit figure) and 卦值 m (0–63);
  gives the Fu Xi order as F_n = 64 − n and the 太乙 order as T_n = n − 1; and builds the Mawangdui
  8×8 方阵 from a first-column / first-row table of lower-trigram values with a 选首排列 fill — the
  row's own trigram promoted to first, the remaining seven kept in the base order — which is the
  three-part rule stated in prose by Shaughnessy and encoded in `solve.py` as `M1∧M3∧M4`. Suggests
  the reconstruction may reproduce the Han designers' method. No count of orderings, no comparison
  with the received order's constraints; consistent with, and earlier than, this project's
  "rule-generated, no combinatorial puzzle" classification of Mawangdui in
  [KING_WEN_PROVENANCE.md §4](KING_WEN_PROVENANCE.md). Cited for 2015 elsewhere in this file
  ([#luojianjin2015](#luojianjin2015)). [read: head, definitions, both formula
  passages, the 选首排列 construction, conclusion and references, from the extracted text
  — keyword windows, not all five pages]

**The 1984–86 Chinese primary literature on the silk order** *(added 2026-10-09; the publications
below were read in full from purchased copies, with tables and numerals read from the page images).*
The manuscript's editio princeps, the [释文](#shiwen1984) of 《文物》1984(3), is the primary witness:
its 64 entries agree with this project's Mawangdui array position for position. Three articles of 1984,
one of 1985 and one of 1986 state the generating rule that Shaughnessy 2022 and
[罗见今 2017](#luojianjin2017) restate. [Yu 1984](#yu1984) (written c. 1976, printed in the same issue)
states all three parts in prose and derives both trigram orders from a diagram built on the silk
《系辞》 sentence 「天地定立……火水相射，雷风相榑」; [Zhang 1984](#zhang1984), in the same issue, states the
upper order and obtains the lower one by pairing the four 阳卦 with the four 阴卦, leaving the promotion
to his table; [Han 1984](#hanzhongmin1984), dated two months later, states all three parts from a 2×4
grid, cites neither, and rejects the diagram derivation; [Liu 1985](#liudajun1985) states all three
parts from a 2×4 grid and notes the four positions the two orders share; [Zhou 1986](#zhoulisheng1986)
restates the rule in 八宫 vocabulary, following Yu. The two derivations are one operation: each diagonal
pair of Yu's diagram is a trigram complement, and the complement of a 阳卦 is a 阴卦. The four 64-position
tables (Zhang pp. 12–13, Yu p. 16, Han p. 23, Liu pp. 54–55) were checked against the primary
publications by hexagram name, and each agrees with the array position for position (64/64); Zhou
prints only worked palaces, which agree with positions 1–16. On priority the five split two against
three, each by argument: Zhang and Han take the received order to be the older, Yu, Liu and Zhou the
silk order.
Outside those five, [Xing 1997](#xingwen1997) (ch. 5, pp. 85–86) and the afterword by Li Xueqin
reprinted in it (written 1993; p. 117: 「传世本卦序一定早于帛书经文卦序」) also take the received
order to be the older.
This project takes no side (see the hedge below) and claims nothing about the rule, which it
only uses.

<a id="shiwen1984"></a>
- **Mawangdui Han-tomb silk-manuscript editorial group 马王堆汉墓帛书整理小组** (1984). "Mawangdui boshu
  «Liushisi gua» shiwen" 〈马王堆帛书《六十四卦》释文〉 [Transcription of the Mawangdui silk *Sixty-four
  Hexagrams*]. *Wenwu* 文物 1984(3): 1–8, plates 1–2. The editio princeps: each hexagram's figure, its
  silk name with the received name in parentheses, and the full text, with no argument. Its 64 entries
  in manuscript order, read by their received-name glosses, **agree with this project's Mawangdui array
  position for position** (64/64; checked 2026-10-09 from the page images). [read in full]
<a id="yu1984"></a>
- **Yu Haoliang 于豪亮** (1984). "Boshu «Zhouyi»" 〈帛书《周易》〉 [The silk-manuscript *Zhouyi*].
  *Wenwu* 文物 1984(3): 15–24. Posthumous (written c. 1976 per the editor's note; the author was a
  member of the silk-manuscript editing group), printed in the same issue as [Zhang 1984](#zhang1984)
  and the [释文](#shiwen1984). Gives (p. 16) a 64-column concordance of the silk names against the 卷后佚书, the silk
  《系辞》, the 汉石经 and the received text; its received-name row agrees with this project's array
  position for position, by name (it prints no King Wen numerals). States the rule in full, in prose
  (p. 17): the upper order 乾艮坎震坤兑离巽, the lower order 乾坤艮兑坎离震巽, and the promotion
  「把下卦的根(艮)提到前面」 — in our holdings, the earliest complete prose statement of it. Derives both
  orders from a diagram on the silk 《系辞》 sentence (reading 火水 as 水火): read 「从左至右」 it gives the
  upper order, and joining 「对角的两卦」 gives the lower. Calls the silk order 「有规律可寻」, unlike the
  received order, which needs the 《序卦传》 to explain it. On priority: 「它的卦序简单，可能是较早的本子」
  (p. 24), expressly as 「可能」. **Counts nothing about orderings**; its numerals are character counts.
  The rest of the article is philological collation, outside this project's scope.
  [read in full]
<a id="zhang1984"></a>
- **Zhang Zhenglang 张政烺** (1984). "Boshu «Liushisi gua» ba" 〈帛书《六十四卦》跋〉 [Postface to the
  silk-manuscript *Sixty-four Hexagrams*]. *Wenwu* 文物 1984(3): 9–14. By the manuscript's editor.
  Gives (pp. 12–13) a 64-row concordance 帛书本 / 唐石经本 / 汉石经残字; this project's array agrees
  with it position for position, by hexagram name (three of his printed King Wen numerals are
  typesetting slips: 遯 as 13 for 33, 屯 as 8 for 3, 震 as 57 for 51). States the rule in prose (p. 13):
  the arrangement is 「以上卦为主」 in the order 乾艮坎震坤兑离巽 (four 阳卦, then four 阴卦), and the
  lower order 乾坤艮兑坎离震巽 comes from pairing the two halves (「阳卦阴卦两两相配」); the promotion
  is in his table, not in words. Takes the received order to be the old one (「知是旧本如此」) and the
  silk order a diviner's mechanical re-arrangement, expressly as 推测. Relates the silk eight-trigram
  order to 邵雍's 文王八卦次序 (children 少中长 against 长中少) and to 卫元嵩's 《元包》 (the same four
  pairs, yin first). **Counts nothing about orderings**: its 8³ = 512 and 512² = 262,144 (p. 10) count
  hexagram *figures* under an eight-numeral alphabet. [read in full]
<a id="hanzhongmin1984"></a>
- **Han Zhongmin 韩仲民** (1984). "Boshu «Zhouyi» liushisi gua qianshuo" 〈帛书《周易》六十四卦浅说〉
  [Preliminary remarks on the sixty-four hexagrams of the silk-manuscript *Zhouyi*]. *Jianghan
  luntan* 江汉论坛 1984(6): 20–24. Dated 1984.5.23. Gives (p. 23) a 64-row 帛书卦序 / 通行本卦序 table
  with King Wen numerals; this project's array agrees with it position for position, by name and by
  numeral. States the rule in full (p. 23): the lower order as the rows of a 2×4 grid, the upper order
  乾艮坎震坤兑离巽 in words, and the promotion 「再以根(艮)为首……依次类推」. Rejects the 《说卦》-diagram
  derivation (「并不能作为这个排列次序的依据」). Argues that the received order is built by 「复」
  (reversal) without regard to trigrams — (64−8)÷2 = 28 pairs, 36 forms split 18:18, and
  「通行本两两相对的卦次在帛书中毫无表现」 (recomputed here: no such pair in the silk order) — so the 64
  were not made by doubling the eight, and the silk order, which was, is the later re-arrangement
  (「其时代必然较晚」). Notes (p. 22) that twelve hexagrams of the received order sit side by side as six pairs whose upper and lower trigrams are exchanged (5/6, 7/8, 11/12, 13/14, 35/36, 63/64) — the observation tested, and shown to be forced by the pairing, in CX-331. **Counts nothing about orderings.** [read in full]
<a id="liudajun1985"></a>
- **Liu Dajun 刘大钧** (1985). "Bo «Yi» chutan" 〈帛《易》初探〉 [A preliminary study of the silk
  *Changes*]. *Wen shi zhe* 文史哲 1985(4): 53–60. Gives (pp. 54–55) a 64-row 帛书本 / 王弼注本 table with
  King Wen numerals; this project's array agrees with it position for position, by name and by numeral.
  States the rule in prose (p. 55) from a 2×4 grid 乾坤/艮兑/坎离/震巽 (the upper order read down the
  columns, the lower order along the rows, the palace trigram 「提到前面」). Notes (p. 55) the four positions
  the silk and received orders share: 1 乾, 32 恒, 57 巽, 61 中孚 (recomputed here) — in our holdings, the
  earliest statement of that observation. Quotes 贾公彦's 《周礼疏》 (7th c.) doubling procedure — lower
  trigram fixed, uppers 乾坤震巽坎离艮兑, the pure hexagram first — and remarks that it, too, shares four
  positions with the received order (乾 需 渐 中孚; recomputed); in our holdings, the earliest quotation of
  贾公彦 in this connection. Notes that the 纳甲 stem order of the trigrams gives the silk lower order
  乾坤艮兑坎离震巽. On priority, sides with Yu: the silk text 「似乎确应象于豪亮先生说的那样，是'较早的本子'」
  (p. 56), the received order a re-arrangement of a doubling order under 非覆即变. **Counts nothing about
  orderings.** [read in full]
<a id="zhoulisheng1986"></a>
- **Zhou Lisheng 周立升** (1986). "Bo «Yi» liushisi gua chuyi" 〈帛《易》六十四卦刍议〉 [Tentative
  remarks on the sixty-four hexagrams of the silk *Changes*]. *Wen shi zhe* 文史哲 1986(4): 25–30, 24.
  Restates the rule (pp. 25–26) as 「阳先阴后」 (the upper order), 「对立统一」 (the lower order as the
  pairs 乾坤·艮兑·坎离·震巽, the trigram complements, from [Yu 1984](#yu1984)'s 《系辞》 sentence) and
  「将每宫的宫卦提到该宫的首位」, in 八宫 / 本宫卦 vocabulary; his worked 乾 and 艮 palaces agree with
  positions 1–16 of this project's array. Quotes, after [Liu 1985](#liudajun1985), 贾公彦's 《周礼疏》 doubling — lower
  trigram fixed, the pure hexagram 「提到首位」 — a Tang precedent for the pure-first promotion in a
  different, lower-fixed frame (recomputed here from the quotation). Takes the received order to be the
  later re-arrangement (「今本卦序才真正是经人改动并重新加以编排的」), answering Zhang 1984 without naming
  him. **Counts nothing about orderings.** [read in full]
<a id="dinglianghao2024"></a>
- **Ding Lianghao 丁亮皓** (2024). "Chonggua wenti zaibian" 〈重卦问题再辩〉 [The trigram-doubling
  question re-argued]. *Zhouyi yanjiu* 周易研究 2024(2): 92–101. Argues that the received-against-silk
  priority question and the trigram-doubling (重卦) question are independent, that neither side's
  evidence settles priority, and that the 64 hexagrams more likely arose from six-line numeral hexagrams
  than from doubling the eight. Reads the 西仁村 paddle numerals (p. 98) as [Li Xueqin 2003](#lixueqin2003)
  is read in this file — reversal pairs of received neighbours, 「只是'覆'的思维，不好说已经有了'变'的观念」
  — and notes (p. 93) that the arrangement in the 清华简《别卦》 agrees with the silk order. Says in prose
  that both the doubling scheme and 非覆即变 admit many orders (p. 94): **no count, no constraint set**;
  its only numerals (7⁶ numeral hexagrams, 2³, 2⁶) count figures. Cited for the paddle reading and the
  priority hedge, which it holds independently. [read in full]

**Resolved 2026-10-09 — the original Chinese publications are cited above and were read in full.**
From 2026-09-03 this paragraph flagged that the two 《文物》1984.3 articles by 張政烺 and 于豪亮 were
uncited and unconsulted, named on the reviewers' identification only, and that the Mawangdui array had
been checked against Shaughnessy's presentation, so an error he inherited would have been invisible
here. *(The flag was raised independently by two review families; its resolution was a purchase and
reads, not a reinterpretation — see [CORRECTIONS.md](CORRECTIONS.md).)* Both articles and
[Han 1984](#hanzhongmin1984) have now been read first-hand, and the array was checked by hexagram name
against the 64-position table printed in each: 64/64 in all three, agreeing with Shaughnessy 2022
Table 11.2. The same day it was also checked against [Liu 1985](#liudajun1985)'s table (64/64, by name
and by numeral) and against the editio princeps itself, the [释文](#shiwen1984) (64/64, by its
received-name glosses). The 2026-07-05 erratum below is still the reminder that this array has been wrong before;
its failure class (wrong octet order, wrong within-octet order) is now excluded against the
publications of record.

**Earliest attestation of the received sequence** (Shaughnessy 2022, ch. 11 — the same chapter Table 11.2 sits in). This is the concrete philology behind the repo-wide hedge that "the dating of the ordering's fixation is debated in modern scholarship": the earliest artifactual witness of the *received* hexagram sequence is the Xiping Stone Classics (175–183 CE). The Fuyang *Zhouyi* (tomb dated 165 BCE) is earlier, but it is too fragmentary to attest any sequence (Shaughnessy 2022, ch. 1). (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) Mawangdui (copied before 168 BCE) attests a *different* ordering in circulation, so the received order's antiquity beyond the early Han rests on inference — on a *reading* of six numeral hexagrams on two late-Western-Zhou pottery paddles ([Li Xueqin 2003](#lixueqin2003); Shaughnessy 2022, pp. 450–452) and on the circumstantial Chu-slip evidence — not on an object that shows the arrangement.

**Expanded 2026-08-16 — two earlier witnesses were missing from this summary.** The paragraph above cited ch. 11 while omitting two witnesses the book discusses (the first in ch. 11, the second in its Introduction, pp. 6–7): the **Shanghai Museum Chu bamboo *Zhouyi*** (c. 300 BCE — the earliest known *Zhouyi* manuscript, ~135 years before Fuyang) and the **Haihun Hou 海昏侯 *Yijing*** (mid-1st c. BCE, a received-*like* order including the 30/34 split). (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) Neither omission was a claim, but a reader checking the cited chapter would have found an unexplained gap. **Why the earliest one does not move the attestation date:** the Chu strips preserve only 34 of 64 hexagrams and **arrived unbound and disordered** (looted and purchased, with no excavation record; see [KING_WEN_PROVENANCE.md](KING_WEN_PROVENANCE.md); Codex final review, F03-003#8), and the published arrangement is the modern editor's own, taken from the received sequence *because* the manuscript is incomplete — [Pu Maozuo 2003](#pu2003), p. 135: 「又楚竹書《周易》尚不完整，本篇卦序排列也暫按今本」. It attests the *existence* of the *Zhouyi* at that date, not its *ordering*. **The full dated record now lives in [KING_WEN_PROVENANCE.md](KING_WEN_PROVENANCE.md)**, which also states which other orderings this project does not study and why; this entry, [the README](../README.md) and [CRITIQUE](CRITIQUE.md) all link there so the record cannot drift apart again.

**ERRATUM (2026-07-05).** From 2026-04-06 to 2026-07-05 the Mawangdui array in `roae.py`/`solve.c` was **wrong** — right octet membership, wrong octet order, wrong within-octet order (a synthesized double loop that matched neither the manuscript nor its own code comment; the cited Wikipedia article contains no sequence at all). The error was caught by cross-checking Shaughnessy 2022 Table 11.2 during a literature audit, and the corrected array was verified against multiple independent sources (Shaughnessy 2022; Cook 2006's full 64-position table; Shaughnessy 1996's generation rule via Rutt's review; S. J. Marshall's biroco.com conversion chart; independent web statements of the rule; and, 2026-10-09, the primary publications themselves — [Zhang 1984](#zhang1984) pp. 12–13, [Yu 1984](#yu1984) p. 16, [Han 1984](#hanzhongmin1984) p. 23 and [Liu 1985](#liudajun1985) pp. 54–55 — by hexagram name, and the editio princeps, the [释文](#shiwen1984)). Consequence: the former claim that Mawangdui satisfies C2 is **withdrawn** — the authentic Mawangdui order has **exactly one 5-line transition**, at the octet seam #48 Jing → #51 Zhen (positions 24→25), where its trigram-block construction resets. C2 is satisfied by King Wen and Jing Fang only (2 of 4 tested orderings), and the former "three of four / classical Chinese design principle" reframing of McKenna's observation is likewise **withdrawn**. All published Mawangdui-derived numbers were recomputed on the corrected array 2026-07-05; no other verdict flipped ([TR-1](../reports/TR1_EIGHT_CENTURIES_MEASURED.md)'s F5 corpus gate and [TR-10](../reports/TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md)'s specificity gate both still pass — in both cases more cleanly). See also:

<a id="jingfang"></a>
- **Jing Fang** (京房, 77–37 BCE). The *Ba Gong Gua* (八宮卦) arrangement is preserved in traditional Yi Jing commentary and divinatory practice. The specific "origin → five worlds → wandering soul (遊魂) → returning soul (歸魂)" convention ROAE uses follows standard sinological sources. Alternative orderings within the same palaces exist; PR welcome for corrections. Traditional attribution of the arrangement to Jing Fang; historical certainty of the full ordering is debated in scholarly literature.

---

## Independent statistical analyses of King Wen vs random permutations

The following projects independently measure statistical properties of
the King Wen sequence by comparing it against a population of random
permutations of all 64 hexagrams. ROAE's framing is different — we
enumerate budgeted slices of the space of orderings satisfying constraints C1–C5 and
compare KW against the orderings in those slices — but several of our findings
align mathematically with this body of work and ROAE should
acknowledge prior/parallel statements of the same phenomenon where
applicable.

- **Chan, Augustin** (2026-04-10). *Statistical Properties of the
  King Wen Sequence: An Anti-Habituation Structure That Does Not
  Improve Neural Network Training*. arXiv:2604.09234 (v2, revised 2026-06-25).
  ([arxiv.org/abs/2604.09234](https://arxiv.org/abs/2604.09234)).
  Code and data:
  [github.com/augchan42/king-wen-agi-framework](https://github.com/augchan42/king-wen-agi-framework);
  Zenodo archive DOI: 10.5281/zenodo.14679537.

  Negative-result study examining whether King Wen's statistical
  properties translate to neural-network training benefits (Chan
  concludes no). Reports Monte Carlo permutation analysis against
  100,000 random baselines.

  **Timing relationship to ROAE: Chan's underlying research
  predates ROAE's enumeration work.** The GitHub repository's
  commit history shows substantive King Wen analysis activity
  clustering in early 2025 through March 2026, indicating
  ~12+ months of prior development. The arXiv preprint was
  submitted 2026-04-10, which was contemporaneous with ROAE's
  project start (April 10-11, 2026 per `HISTORY.md`), but the
  *underlying research findings* in the paper were developed
  prior to ROAE's existence. **Where ROAE makes claims that
  match Chan's findings, those should be acknowledged as prior
  art rather than parallel discovery.** ROAE arrived at the
  same mathematical observations (specifically: KW's mean
  Hamming distance, lag-1 autocorrelation, within/between-pair
  asymmetry) independently and via different methodology, but
  Chan published first.

  The arXiv preprint is the formal publication; the GitHub
  repository is the code, paper sources, and reproducibility
  materials.

  Five reported statistical properties of King Wen, of which
  several **overlap with ROAE's findings as the same phenomenon
  under different framing**:

  1. **Mean Hamming distance between consecutive hexagrams: 3.35**
     (98.2nd percentile vs random; sigma=0.15). ROAE's C5 enforces
     the exact distance-distribution multiset
     `{1: 2, 2: 20, 3: 13, 4: 19, 6: 9}`, whose mean is exactly
     `(1·2 + 2·20 + 3·13 + 4·19 + 6·9) / 63 = 211/63 ≈ 3.349`.
     **Same number, same phenomenon** — augchan42 measures it
     statistically vs random permutations; ROAE encodes it as a
     hard constraint. Either framing is valid; readers should be
     aware of both.
  2. **Lag-1 autocorrelation of Hamming distances: −0.251**
     (3.7th percentile, p=0.037 — large transitions followed by
     small). ROAE's `CRITIQUE.md` independently reports the
     Wald-Wolfowitz runs test on the difference wave detecting
     alternation (Z=+2.13, p=0.033). **Same phenomenon, similar
     significance, different statistical tests.** ROAE notes the
     finding does not survive Bonferroni correction across our
     test battery (threshold p<0.0018); augchan42's measurement
     stands on its own without multiple-comparison correction.
  3. **7/16 groups of four consecutive hexagrams have exactly 12
     yang lines** (99.8th percentile, p=0.002). **NOT measured in
     ROAE's analyses.** This is unique to augchan42 and we do not
     claim it. If a future ROAE analysis investigates yang-balance
     in groups of consecutive hexagrams, this finding should be
     attributed to augchan42.
  4. **Within-pair vs between-pair Hamming-distance asymmetry:
     0.63 coefficient** (99.2nd percentile) — Chan's figure, not reproduced here ⚠ *(noted 2026-09-25, Codex v3 review V3A-010#3: on `verify.py`'s `KW` the within-pair mean Hamming distance is 120/32 = 3.75 and the between-pair mean 91/31 ≈ 2.935, a difference of ≈0.8145, not 0.63; Chan's own definition of the coefficient is not restated in this entry, so this is a flag, not a refutation)*. ROAE's C1 (pair
     structure) STRUCTURALLY forces within-pair distances into
     `{2, 4, 6}` via the reverse/complement construction — in every
     C1-valid ordering they form exactly the multiset
     `{2:12, 4:12, 6:8}`: the 28 reverse pairs at 2, 4 or 6 (the four
     at 6 being those where reversal coincides with complementation),
     and the 4 remaining complement pairs always at 6 — while
     between-pair distances are unrestricted. ⚠ **[CORRECTED
     2026-09-01 — this line put 0 in C1's within-pair distance set and
     gave reverse pairs a single fixed distance of 2. Neither holds.
     Distance 0 cannot occur, because no hexagram is its own partner
     under either operation, and the reverse pairs are spread across
     2, 4 and 6. Re-derived from scratch over `verify.py`'s `KW` and
     `PAIRS` — no solver binary and no enumeration artifact involved;
     the same multiset is published at
     [SPECIFICATION.md](SPECIFICATION.md) §"Theorem (Trigram-level
     structure, 2026-07-11)" and machine-checked as `within_multiset_general` in
     [`lean/TrigramTheorems.lean`](../lean/TrigramTheorems.lean),
     which proves the counts at distances 0 and 1 are both zero. The
     augchan42 asymmetry finding this paragraph credits is
     unaffected.]** ROAE's
     `CRITIQUE.md` notes this structural consequence. **Same
     phenomenon, different framing** — augchan42 measures the
     resulting asymmetry as statistical surprise vs random; ROAE
     encodes the underlying structure as constraint C1.
  5. **Surprise distribution variance: KW 0.390 vs random 0.202**
     (Levene's test p=0.009). **NOT measured in ROAE's analyses.**
     Information-theoretic surprise framing is unique to augchan42's
     work.

  **Methodological independence note.** ROAE's enumeration approach
  (3.4B canonical orderings under C1+C2+C3+C4+C5 at 100T-d3) and
  augchan42's Monte Carlo approach (KW vs 100K random permutations)
  are complementary, not redundant: each addresses a different
  baseline. ROAE characterizes KW relative to other constraint-
  satisfying orderings; augchan42 characterizes KW relative to
  arbitrary permutations. A claim like "KW maximizes inter-state
  change at the 98.2nd percentile" is true in augchan42's frame
  (vs random) and tautological in ROAE's frame (C5 enforces the
  exact distribution); a claim like "KW sits at the C3 ceiling
  among C1–C5-satisfying orderings" is true in ROAE's frame
  and not directly addressed in augchan42's.

  **What ROAE should cite vs not.** When ROAE makes claims that
  touch findings 1, 2, or 4 above (mean Hamming distance,
  lag-1 autocorrelation, within/between-pair asymmetry), the
  augchan42 paper should be cited as prior art (Chan published
  first; ROAE's statement is independent but later — the timing note above; Codex final review, F03-001#13). Findings 3 (yang-balanced
  groups of 4) and 5 (surprise distribution variance) are
  augchan42-original; ROAE should not claim them and should
  attribute them when discussing.

## de Bruijn sequences and I Ching

The natural correspondence between B(2, 6) de Bruijn sequences (cyclic 64-bit sequences containing every 6-bit window exactly once) and permutations of the 64 hexagrams has been noted in the I Ching literature and online discussion, though usually in passing rather than as a systematic study:

<a id="yangxiong"></a>
- **Online discussions** (e.g., the [I Ching Community](https://www.onlineclarity.co.uk/friends/archive/index.php/t-10608.html) forum) have pointed out the correspondence, sometimes citing classical Chinese figures like **Yang Xiong** (揚雄, 53 BCE – 18 CE) as having anticipated de Bruijn-like structures in the *Taixuanjing* (*Canon of Supreme Mystery*), which uses ternary rather than binary.
<a id="vanaardenne-debruijn1951"></a>
- **van Aardenne-Ehrenfest, T. and de Bruijn, N. G.** (1951). "Circuits and trees in oriented linear graphs." *Simon Stevin* 28: 203–217. The BEST theorem; used by ROAE to count B(2, 5) Eulerian circuits (= 2^27 = 134,217,728 with fixed starting vertex).
<a id="lizhe2025"></a>
- **Li Zhe 李喆** (2025). "Xiaoxi xunhuan: shenggua yu guaxu xinjie" 〈消息循环：生卦与卦序新解〉 [Waxing-waning
  cycles: a new reading of hexagram generation and ordering]. *Anyang shifan xueyuan xuebao* 安阳师范学院学报
  27(1): 30–37. A recent Chinese-literature sighting: proposes a 64-line cyclic word containing every six-line
  window once — a B(2, 6) de Bruijn cycle — as a hexagram ordering, with the twelve 辟卦 as the 12-line case.
  Gives two such sequences (complements of each other; checked here to be de Bruijn cycles) and says the
  answer is not unique; **gives no count**. Of its structural claims, "no run of exactly five equal
  lines" holds for every B(2, 6) cycle; "乾 and 坤 always adjacent" and "既济 and 未济 always adjacent" are
  not necessary (both fail on other de Bruijn cycles); its fourth, that such an order 「完全打破了《周易》本传中的错综秩序」, says in words, without proof, what the C1 result below makes exact. [read in full]

ROAE's **exhaustive enumeration of all 2^27 B(2, 6) permutations and analytic proof that 0 satisfy C1** (via the period-4 contradiction) is believed novel. If a prior rigorous null-model test of B(2, 6) permutations against King Wen's structural constraints exists, please notify.

### Gray codes, recreational mathematics, and the I Ching

<a id="vanderblij1967"></a>
- **van der Blij, F.** (1967). "Combinatorial aspects of the hexagrams in the Chinese Book of
  Changes." *Scripta Mathematica* 28(1): 37–49 (Zbl 0157.33001; Hacker, Moore & Patsco 2002,
  B:437, date the same issue 1966 — we follow zbMATH, Cook 2006, and Nielsen 2003 in citing
  1967). The earliest Western mathematical-journal treatment of the hexagrams we have located.
  Per the H/M/P annotation it explains the Fu Xi ordering as binary counting, relates the
  Ho Tu / Lo Shu diagrams to the trigram arrangements, computes yarrow probabilities, and
  concedes the King Wen order is *still unsolved* — seven years before Gardner's column. Not
  prior art for any ROAE constraint; it documents that the ordering problem was formally open.
  Known at annotation level only; primary text not yet obtained (*Scripta Mathematica* ceased
  1973; interlibrary-loan route). Corrections welcome.
<a id="gardner"></a><a id="gardner1974"></a>
- **Gardner, Martin** (1974, January). "Mathematical Games: The combinatorial basis of the
  *I Ching*, the Chinese book of divination and wisdom." *Scientific American* 230(1): 108–113.
  [doi:10.1038/scientificamerican0174-108](https://doi.org/10.1038/scientificamerican0174-108)
  (Reprinted in *Knotted Doughnuts and Other Mathematical Entertainments*, 1986.) States the C1
  pairing rule (each odd-numbered hexagram followed by its inverse, or its complement when
  reversal-symmetric), then asks whether any mathematical order determines the succession of the
  hexagram *pairs* — "This is an unsolved problem" (p. 108). The mainstream-1974 statement, at
  exactly the pair-quotient granularity ROAE enumerates over, that the ordering problem was
  open; the column Davis (2012, p. 84 n6) cites for the absence of global mathematical pattern
  beyond the pairing, and the source of the yarrow vs. three-coin moving-line probabilities
  (1/16 vs. 3/16) that Clarke (1987) builds on. [read — scan in hand; page span verified against
  the scan, the publisher's metadata, and Beebe's *Scientific American* bibliography. Hacker,
  Moore & Patsco (2002, B:147) print the span as 109–113; 108–113 is correct.]
<a id="gardner1972"></a>
- **Gardner, Martin** (1972, August). "Mathematical Games: The curious properties of the Gray
  code and how it can be used to solve puzzles." *Scientific American* 227(2): 106–109.
  [doi:10.1038/scientificamerican0872-106](https://doi.org/10.1038/scientificamerican0872-106)
  The Gray-code column; background for ROAE's Gray-code null family. (We have not read this
  column first-hand; whether it itself connects Gray codes to the I Ching is unverified, so the
  I Ching connection is scoped to the 1974 column.)
<a id="savage1997"></a>
- **Savage, Carla D.** (1997). "A survey of combinatorial Gray codes." *SIAM Review* 39: 605–629. [doi:10.1137/S0036144595295272](https://doi.org/10.1137/S0036144595295272) Standard reference on Gray code families.

ROAE's **analytic proof that no 6-bit Gray code satisfies C1** (Hamming-1 adjacency is disjoint from C1's required {2, 4, 6}) is believed novel but straightforward; it follows trivially from the Gray code definition.

---

## The (Z/2)⁶ hexagram algebra and hexagram-level group actions — priority ceded

*(Section added 2026-07-30, novelty-gate review. These entries close the repo's largest citation gap:
the Chinese and Japanese algebraic literature on the hexagram set, previously uncited anywhere in
this repository.)*

The algebraic framing this project uses — the 64 hexagrams as (Z/2)⁶ under line-wise XOR, with the 8
self-reverse hexagrams as an order-8 subgroup whose cosets organize the reversal-pairs — is
prior art: Ouyang Weicheng 欧阳维诚 ([1992](#ouyang1992)) proved the group structure and read the
Jing Fang, Mawangdui, and Fuxi sequences as subgroup-coset arrangements, and Suenaga Takayasu
末永高康 ([2012](#suenaga2012)) independently developed the same machinery and initiated counting
the arrangement space, computing the number of order-8 subgroups exactly (1395 = [6 choose 3]₂) and
posing, though not completing, a full product count. ⚠ **[CORRECTED 2026-09-01 — this framing named the
order-8 subgroup as the set of self-*complementary* hexagrams, here and again in the
[Suenaga 2012](#suenaga2012) entry below. Under this repository's own `comp(h) = h ⊕ 63` that set is
**empty** — [SPECIFICATION.md](SPECIFICATION.md) §Definitions says so directly, since a fixed point would
require 63 = 0 — so the construction as written yielded nothing and the cosets could not be built from it.
The order-8 XOR subgroup is the **self-reverse** set, the eight hexagrams fixed by 綜 rather than by 錯;
it is closed under XOR, and it is the same eight this file already calls self-reverse in the
[Wu Cheng](#wucheng) entry (his 正對不反易者四). Both sites are corrected. This matters beyond wording
because these two sentences describe **Ouyang's and Suenaga's** mathematics, not this project's, and the
wrong fixed-point set misstated their result. Checked from scratch over `verify.py`'s primitives: no
hexagram satisfies `h ^ 63 == h`; the eight satisfying reversal-fixity are {0, 12, 18, 30, 33, 45, 51, 63}
and are XOR-closed.]** We claim no originality for this framing or for
the idea of counting hexagram-arrangement spaces; the contributions here are the exact
full-scale counts at the C1∩C2∩C4 and C1∩C2∩C4∩C5 layers (with validated estimates for C1–C5 and
C1–C7, which remain estimates — TR-11 §10) — a different counting object — the equivariance-ceiling theorem, and the
machine-checked formalization.

By our current accounting ROAE is the **seventh arrival** at this algebra that we count as an independent arrival (for Yuan and Cao on plausibility only; see the end of this paragraph) (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37H-M)
*(corrected 2026-08-29 from "fifth" — two further arrivals, read first-hand in the 2026-08
acquisition round, joined the chain; see [CORRECTIONS.md](CORRECTIONS.md))*:
[Goldenberg (1975)](#goldenberg1975) (first Western) → Ouyang (≤1986, framework; his 1990
卦序探原 already states the group with a nested subgroup chain — see [#ouyang1990](#ouyang1990);
[1992](#ouyang1992), fullest, with proofs and cosets; [1993](#ouyang1993), book-length) → **[Yuan Zuoxing 袁作兴
(1991)](#yuanzuoxing1991)** (states the (Z/2)ⁿ tower and the finite-abelian-group conclusion for
the hexagram set, with the power-set identification; the received sequence is never discussed) → **[Cao Hongjun, Li
Shuzhong, and Liu Yanan (1995)](#caohongjun1995)** (re-proves the order-64 abelian group by
componentwise XOR and adds a topological-group structure; the received sequence is never discussed) →
[Suenaga (2012)](#suenaga2012) (independent, adds counting) →
[Radisic (2026)](#radisic2026) (Lean-verified matching layer) → ROAE, with
[Schöter (1998)](#schoter1998) a further independent-then-crediting arrival (he reports the bulk of
his work predated his awareness of Goldenberg). Neither Yuan nor Cao cites Ouyang (verified against
the papers themselves), so their independence from him is plausible but not provable from the
texts; neither is earlier than Ouyang, and [Goldenberg 1975](#goldenberg1975) precedes them all (Codex fix-verification, FV-G4-C2#5). All of these act on the
**hexagram set**; none states a group acting on the space of admissible **orderings** (TR-5's object),
enumerates that space, or proves a ceiling on it.

<a id="ouyang1990"></a>
- **Ouyang Weicheng 欧阳维诚** (1990). "Zhouyi guaxu tanyuan" 周易卦序探原 [Tracing the origin of the
  Zhouyi hexagram sequence]. *Qiusuo* 求索 1990(6): 70–74, 64. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) The sharpest published statement of the
  **no-intrinsic-order / under-determination** position: the hexagrams have no intrinsic order; an
  ordering must be imposed by added conditions, "like defining an ordered set in mathematics" — plus
  five proto-axiomatic requirements for any such condition set (本质性/和谐性/完备性/简单性/有效性).
  Speculative/programmatic, not a measurement; ROAE's 5.21×10³¹ C1–C7 survivor count is the
  quantitative form of the position he articulated. [analyzed]
<a id="ouyang1992"></a>
- **Ouyang Weicheng 欧阳维诚** (1992). "Yiqun yanjiu" 易群研究 [A study of the Yi group]. *Zhouyi
  yanjiu* 周易研究 1992(3): 69–77. **The fullest hexagram-level group theory located by
  this project** ([Goldenberg 1975](#goldenberg1975) precedes it) (corrected; [CORRECTIONS](CORRECTIONS.md) CX-35T-C): proves the 64 hexagrams form an abelian group ≅ (Z/2)⁶ (his framework dates to
  *Hunan shuxue tongxun* 湖南数学通讯 1986(1)), develops a named subgroup lattice with a subgroup
  chain and expansion theorem, and — twenty years before Suenaga — exhibits the Jing Fang, Mawangdui,
  and Fuxi sequences' 8×8 squares as **subgroup × coset partitions** (his 可乘划分). His counting
  objects (卦变 transformation distances; subgroup orders) are disjoint from ROAE's ordering
  counts. *(An earlier version also listed magic squares, with a count of 384: that figure is printed on journal p. 68, where this article's notes continue (「下转第68页」), but in the tail of a different article sharing the page; page-checked 2026-10-08.)* Notable intellectual history: in 1987 (*Chuanshan xuebao* 船山学报 1987(1): 116–123) the
  same author — the framework's originator — argued that the 64 hexagrams, as co-equal mathematical models, admit **no**
  intrinsic order, so that ordering them is "impossible and unnecessary" (不可能也不必要给他们排成顺序, p. 122; endorsing Wang Chuanshan);
  by 1990 he had **reversed** this denial and was seeking the ordering's constraint principles. We
  cite the 1987 denial only as evidence that even a sophisticated algebraist initially judged the
  ordering problem empty — not as a standing assessment (he retracted it himself). [analyzed]
<a id="ouyang1993"></a>
- **Ouyang Weicheng 欧阳维诚** (1993). *Zhouyi de shuxue yuanli* 周易的数学原理 [The mathematical
  principles of the Zhouyi]. Wuhan: Hubei jiaoyu chubanshe 湖北教育出版社, 1993年8月第1版 (copy read:
  1994年11月第2次印刷), 254 pp., ISBN 7-5351-1088-6; preface dated 1992-11-22. The book-length form
  of his 1986–1992 programme: the hexagrams as 6-dimensional Boolean vectors in the same bit
  convention this repository uses (bottom line first; 屯 = 010001₂ = 17, p. 188), the
  order-64 abelian group under line-wise XNOR with 乾 as identity, proved isomorphic to the XOR
  form (p. 93), a subgroup chain ending in the order-16 subgroup of the sixteen hexagrams that
  are self-reverse or reverse-equals-complement (pp. 90–91, 190) — the same sixteen that bound
  this project's C1 fixed-point analysis — and the 方图定理 (p. 198) reading the Mawangdui, Jing
  Fang and Fuxi 8×8 squares as subgroup × transversal multiplication tables (his 1992 result
  restated). On the received sequence (§8.2, pp. 184–203) he restates the no-intrinsic-order
  position in its sharpest form (「易卦集A是一个无序集…必须…引进一种顺序关系R」, pp. 188–189), observes that
  the sixteen sit at positions 1–2, 11–12, 17–18, 27–28, 29–30, 53–54, 61–62, 63–64, and
  offers a circle-rotation reconstruction he labels a conjecture (「一种猜想」, p. 189) with
  non-deterministic steps (p. 193). **The book contains no count, bound or estimate of any
  ordering space**; its counting (§6.1, pp. 125–131) is 2⁶, the eight self-reverse and eight
  reverse-equals-complement hexagrams, and the binomial yang-count classes (the (x+y)⁶ expansion on p. 129 is misprinted as 1, 6, 10, 15, 10, 6, 1; the class sizes are 1, 6, 15, 20, 15, 6, 1, as in his own quotation of 朱熹 on p. 56). We credit him with
  the earliest book-length statement of the algebra this project computes in; the exact and
  estimated counts, the ceiling theorem and the formalisation are not anticipated. His
  announced 《卦群与卦序》 (ref. ④ of the 1992 paper) is not cited in the book; the book's §8.2 is
  consistent with that title, but the identity is unverified. [purchased copy; read in full;
  the ch. 4 theorems and the §8.2 position claims re-derived against `verify.py`'s
  bit operations, with a negative control]
<a id="yuanzuoxing1991"></a>
- **Yuan Zuoxing 袁作兴** (1991). "Yigua jiegou de shuxue tedian" 易卦结构的数学特点 [Mathematical
  characteristics of the structure of the hexagrams]. *Changsha shuidian shiyuan xuebao*
  长沙水电师院学报 1991(3). Proves group/matrix structure on the **hexagram set**: states the
  (Z/2)ⁿ tower and the finite-abelian-group conclusion, with the power-set identification. Term
  profile measured from the full text: 群 17 · 矩阵 17 · 卦序 **0** — the received sequence is never discussed, and there is no
  count, bound, or estimate of orderings. Predates [Cao Hongjun et al. (1995)](#caohongjun1995) on
  the abelian-group result by four years (an internal record briefly took him for the earliest
  arrival in our collection; the 1990 Ouyang passage above is earlier — see
  [#ouyang1990](#ouyang1990)); does not cite Ouyang. [read in full; adjudicated]
<a id="caohongjun1995"></a>
- **Cao Hongjun 曹红军, Li Shuzhong 厉树忠, and Liu Yanan 刘亚楠** (1995). "«Yijing» guaxiang fuhao
  de tuopu qun jiegou" 《易经》卦象符号的拓扑群结构 [The topological-group structure of the Yijing
  hexagram symbols]. *Zhouyi yanjiu* 周易研究 1995(2): 75–79 *(issue number corrected from an
  earlier internal record giving 1995(5))*. Re-proves the order-64 abelian group by componentwise
  XOR and adds a topological-group structure, on the **hexagram set**; the received sequence is never discussed, no
  counting of orderings; does not cite Ouyang. [read in full; adjudicated]
<a id="shen1936"></a>
- **Shen Youding 沈有鼎** (1936a). "Zhouyi xugua gugou dayi" 周易序卦骨构大意 [Outline of the
  skeletal frame of the Zhouyi hexagram sequence]. *Beijing chenbao* 北京晨报, "Sibian" 思辨
  supplement no. 36, **6 May 1936**, p. 11. — (1936b). "Zhouyi guaxu fenxi" 周易卦序分析 [Analysis
  of the Zhouyi hexagram sequence]. *Zhexue pinglun* 哲学评论 **7(1), September 1936**. Both
  reprinted in 《沈有鼎文集》 (*Shen Youding wenji*), 人民出版社 1992, pp. 97–98 and p. 99
  respectively; ISBN 7-01-001170-2. Source notes and quotations below are read from that edition.
  **Dates and venues verified against the 1992 reprint 2026-08-15**, correcting an earlier working
  assumption in this project that Shen's sequence work was 1984; the 1984 item cited in the
  secondary literature must be a reprint or notice. Note for anyone repeating the search: 1936a is a
  **newspaper supplement**, which CNKI does not index, so a CNKI null on it is evidence about CNKI's
  coverage and not about the work.

  Shen partitions the 64 hexagrams into **16 主卦 (principal) and 48 散卦/从卦 (subordinate)** by
  whether inner and outer trigrams share generational rank 序 (老/长/中/少), the sixteen falling into
  **six groups** (乾坤; 泰否; 坎离; 既/未济; 震艮巽兑; 咸恒损益) and comprising the eight doubled
  trigrams 八卦自重 plus the eight whose six lines all correspond. In 1936b he frames the sequence as
  built on a **"Principle of Architectonic" (建构原则)** rather than a **"Principle of Continuity"
  (平等原则)** — his own English terms — with the sixteen 立其骨构 ("establishing the skeletal
  frame") and **three 序**: 回互 for the upper canon, **顺布 for the lower, and 交错 spanning both** (「回互之序用于上篇，顺布之序用于下篇。而交错之序通上下篇」, p. 98; p. 99 agrees). **Six patterns are named and none is defined** — the three 序 above, and the **三势** 抱, 插, 嵌
  (mentioned at p. 98 as 上下篇各有抱插嵌三势). Neither 1936a nor 1936b defines any of the six, and
  [Xing Wen 2021](#xingwen2021) does not either.
  In [Xing 1997](#xingwen1997) we found no definition of any of the six either: of the six terms we
  found only 回互 used there, and only by example. Li Xueqin's afterword, reprinted there, says of
  the attempt to recover Shen's structure 「我们辗转推求，不知能否符合沈先生的本意」 ("we have sought
  it by one roundabout inference after another, and do not know whether it matches Mr. Shen's
  original intent", Xing 1997, p. 118).

  **Scope, as far as these two papers go:** every quantity Shen states counts members of a defined
  **class of hexagrams**; we find no count or bound on **orderings**, no ceiling, no uniqueness
  claim, and no proof. Where the symmetry that later becomes Zhang's 错综 orbit does appear —
  逆顺错综，处处对称 — Shen writes 不详述 ("not elaborated"), 限于篇幅.

  **One further primary detail (added 2026-08-29), verified against [Huang Pei-jung's 2011
  report](#huangpeirong) quoting [Xing Wen 1996](#xingwen1996)'s appendix printing** (our ILL read
  of the 1992 reprint recorded the block *counts*; the text also names the members): 1936a
  enumerates every subordinate block, splitting the lower-canon blocks at the half-block level —
  上篇散卦之次乾坤者八卦，屯蒙需訟師比小畜履是也 … 中次震艮者半，漸歸妹豐旅是也；次巽兌者半，
  渙節中孚小過是也 … 次損益者半，夬姤萃升困井革鼎是也. These are hexagram-level placements of the
  received order, stated by enumeration; the constraints this project labels C6/C7 pin adjacencies
  inside exactly this articulated region (pairs 25–28). As with the rest of 1936a this is
  description of the received sequence, not a derivation — see the C6/C7 provenance notes in
  [SPECIFICATION.md](SPECIFICATION.md). (Verbatim re-verification of the 1992 reprint's p. 98
  against this fuller quotation is queued for the next physical-volume session.)

  **Do not read that brevity as undeveloped thinking.** In the *same year*, in
  评《东西乐制之研究》 (《清华学报》11(1), **1936年1月**, in the same collected volume at pp. 87–96),
  Shen defines his terms precisely (自然段落 / 优越段落 / 殊胜音差), tabulates them, corrects the
  reviewed author's arithmetic, and verifies to five decimal places — his 优越段落 2, 5, 12, 41, 53,
  306, 665 are exactly the continued-fraction convergent denominators of log₂(3/2), derived by hand.
  Four months later he named six patterns and defined none, in a **newspaper column**; 1936b runs to
  不足二百字. **The brevity tracks the medium.** This removes one explanation for the missing
  definitions — it does not supply them, and it licenses no reconstruction: a definition fitted to
  the King Wen sequence would be unfalsifiable however confident one is that Shen had something
  definite in mind. This reading is offered as a
  reading and **corrections are welcome**; it concerns only 1936a/1936b, and 《周易》释词 (same
  volume, pp. 176–186) is not covered by it.

  **Two attribution notes.** (i) **张清宇 (Zhang Qingyu) is a co-editor of the 1992 collected
  works** (with 刘培育 and 诸葛殷同; editors' preface signed 1991-05-16), so his crediting of Shen in
  [1998](#zhang1994) is first-hand rather than citation-chain — and his 1998 title
  《六十四卦方图和**周易卦序分析**》 incorporates the title of Shen 1936b verbatim. (ii) Shen
  himself credits a predecessor: 予初创此说，以为前人所未发，近读崔东璧遗书易卦次图说，乃与予说不谋而合 —
  having thought the account 前人所未发, he found that **崔述 (Cui Dongbi 崔东壁, 1740–1816)** had reached it
  independently. **Reference corrected 2026-08-15** against Xing Wen 2021, who works directly from
  Cui: the work is 《**易卦图说**》, of which 《易卦次图说》 is one of three constituent essays
  (alongside 《易卦画图说》 and 《易十二卦应十二月图说》); Xing cites it in 《崔东壁集》 (Shanghai:
  群学社, 1928), pp. 2–21, and reproduces its diagrams from the **woodblock
  edition cut by Cui's disciple 陈履和** (its colophon is dated 道光四年/1824; an "1817 (嘉庆二十二年)" date given here earlier is corrected, as in the [Cui Shu](#cuishu) entry — Codex final review, AIF-001#8) **The correction concerns which EDITION Xing works from, and which work the essay sits inside —
  not where it lives.** Shen's own sentence, quoted above, says he read it 在崔东璧遗书, and that is
  not in dispute: Cui's writings were compiled by 陈履和 as 《崔东壁遗书》 (道光四年/1824). What this
  project had wrong was treating 《易卦次图说》 as a standalone work, when it is one of three essays
  *inside* 《易卦图说》 — and searching for the wrong title is why earlier digital searches returned
  nothing.
  Xing judges the convergence with Shen genuine (「这确实与沈先生的卦序论"不谋而合"」), and Cui
  claims the novelty himself: 纯卦人皆知之，而交卦则罕有言者。反对人多言之，而平对则罕有及者. Shen scopes the convergence himself:
  至散卦之排列，崔氏未详其故 — Cui does **not** account for the arrangement of the 48 subordinate
  hexagrams, which is where all of Shen's 三序/三势 material sits. Cui's text was **read from the print
  2026-08-16** — Kansai University 内藤文庫 IIIF scan, with the ctext transcription agreeing
  character-for-character on every load-bearing sentence; see the [Cui Shu](#cuishu) entry. Shen's 1936
  report is the corroborating secondary route, not the only one. ⚠ **[CORRECTED 2026-09-01 — this sentence
  said the project had not examined Cui's text and recorded the attribution as resting on Shen's report
  alone. Two named routes to that text, one of them dated and first-hand, are documented in the
  [Cui Shu](#cuishu) entry below. The sentence carried no date and no marker of its own, and it sits in a
  passage a reader would use to grade this project's evidence quality — exactly the reader it misled.
  Related and reported rather than changed here: the consultation-status inventory further down labels the
  listed classical sources secondary as a class, while the [Lai Zhide](#laizhide), [Cui Shu](#cuishu) and
  [朱元昇](#zhuyuansheng) entries each document direct transcription.]**

  **The 1936 pieces state nothing orbit-theoretic — though one of them turns out to be
  orbit-theoretic in extension.** Shen claims no group, no action, and no orbit; in that sense they
  attest the 16/48 skeleton decomposition and no more. But his six groups are not merely K₄-closed:
  computing over all 64 hexagrams, **they are exactly the six K₄ orbits of his sixteen** (sizes
  2,2,2,2,4,4), and this is forced — 错 is the identity on generational rank while flipping gender,
  综 is the identity on gender while permuting rank by the transposition (长 少) fixing 老 and 中, . 错 acts componentwise on (lower, upper); **综 SWAPS them** —
  (lower, upper) ↦ (rev(upper), rev(lower)) — so it is not a diagonal action, and an earlier revision
  of this entry describing it as one was wrong. The invariance holds regardless: both generators
  apply the *same* rank map to each component, and Shen's criterion asserts the two components' ranks
  are EQUAL — a condition preserved by a componentwise map and by a swap alike. **This is our observation, not his claim** — reproduce with
  `python3 verify.py --check-shen-orbits` (reads no files). Both halves belong in any account:
  the concept is absent from 1936, the extension is not. If Zhang's credit to Shen concerns the 错综不变组 idea, it must rest on later Shen
  material or on Zhang's first-hand knowledge as a commissioned editor — not on anything in 1936a/b.
  The two claims should be kept apart in any account of the lineage.

  **Do not conflate Shen's sixteen with Zhang's sixteen.** They are different objects that share a
  number: Shen's are sixteen individual hexagrams; Zhang's canonical 交综 count is a count of orbit
  classes. **Shen's sixteen** overlap the eight self-inverse hexagrams
  (乾坤颐大过坎离中孚小过) in only four (乾坤坎离), and the eight self-错综 hexagrams
  (泰否既济未济随蛊渐归妹) in only four (泰否既济未济). *(Corrected 2026-08-15: this previously made
  "Shen's eight doubled-trigram hexagrams" the subject of both clauses, which is false — their
  intersection with the self-错综 eight is EMPTY.)* Shen nowhere states or uses the K₄ coincidence noted above.

  *Edition orthography, if quoting the 1992 reprint verbatim:* it prints 即 for 既 throughout
  既济/未济, and 首干 for 首乾 on p. 99.
<a id="xingwen1996"></a>
- **Xing Wen 邢文** (1996). "Shen Youding xiansheng guaxu lun" 沈有鼎先生卦序論 [Mr. Shen
  Youding's theory of the hexagram sequence]. *Zhongguo zhexue* 中國哲學 17 (March 1996), with
  Shen's two 1936 pieces printed as appendices — the printing [Huang Pei-jung
  (2011)](#huangpeirong) quotes from; predates and underlies [Xing 2021](#xingwen2021). Known to
  us through Huang 2011's extended quotations, not yet examined first-hand; cited here for the
  appendix printing and the lineage documentation. [located]

  **Further details, from [Xing 1997](#xingwen1997)**, the author's own book: the volume is
  published by Yuelu shushe 岳麓书社 (Changsha), 1996 (Xing 1997, p. 69 n. 15; bibliography, p. 258);
  the full title is 〈沈有鼎先生卦序论——兼论帛书《周易》的卦序特征〉. The book gives the article as
  pp. 166–185 (p. 69 n. 15; bibliography, p. 278) and Li Xueqin's afterword as pp. 189–190
  (p. 116 n. 16; bibliography, p. 262); one note (p. 111 n. 1) points readers to pp. 166–190, which
  spans both. We did not find it saying what stands on pp. 186–188. We found no month for the
  volume where the 1997 book cites it, so "March 1996" above rests on Huang Pei-jung alone. The
  journal volume itself is still not examined first-hand; the author's abstract of the article
  (Xing 1997, appendix 1) and Li's afterword (appendix 2) have been read in full.
<a id="xingwen1997"></a>
- **Xing Wen 邢文** (1997). *Boshu Zhouyi yanjiu* 帛书周易研究 [Studies on the silk-manuscript
  *Zhouyi*]. Beijing: Renmin chubanshe 人民出版社 (Zhongguo chuantong wenhua yanjiu congshu); 1st ed.
  Nov. 1997, 2nd printing Dec. 1998. ISBN 7-01-002683-1. Its middle part (chs. 4–6, pp. 65–110)
  treats the Mawangdui order: the generating rule this project uses is stated on p. 69 and
  tabulated (Tables 4.1, 5.7), and the order of Table 5.7, which is given in received hexagram
  names, agrees with our array at all 64 positions. Following Li Xueqin, it argues that the
  received order is the older, because the silk commentaries mostly cite hexagrams in the received
  order and the silk order's strict regularity marks it as a rearrangement (pp. 82–86). Appendix 1
  (pp. 111–116) is the author's abstract of [Xing 1996](#xingwen1996); appendix 2 (pp. 116–118)
  reprints Li Xueqin's afterword to it (dated 26 Dec. 1993), with the journal printing's errors of
  editing and proofreading corrected without being marked (p. 116 n. 16: 径改不注). **Scope:** of
  [Shen Youding](#shen1936)'s six pattern terms we found only 回互 in the book, used by
  illustration; the other five we did not find in Shen's sense. Xing calls Shen's theory 难索确解
  ("hard to pin down", p. 112). The 同德数 count (how many of the line pairs 1/4, 2/5, 3/6 have
  like polarity, as his examples show) belongs to Xing's own analysis: by his account Shen names
  同德 and 合德 without defining 德 (p. 113), and Xing takes Cheng Yi's 同德相应 as a starting point
  and counts from there (p. 114). Its upper-canon display (pp. 114–115) was, by the book's own
  note, left out of the journal printing (p. 114 n. 14). We found no count or bound on orderings in
  the book. One misprint for anyone using its tables: the last row of Table 2.1 (p. 37) gives 益
  the received number 64 for 42 (Table 5.4, p. 83, has it right). Pages 65–103 and 111–118 were
  checked page by page against the print and the rest was not, so wherever this file says that
  something was not found in the book, that is firm for those pages and provisional elsewhere.
  [read in full; pp. 65–103 and 111–118 checked page by page against the print]
<a id="xingwen2021"></a>
- **Xing Wen 邢文** (2021). "Fenxing yixue chutan: zai tan Shen Youding xiansheng guaxu lun"
  分形易学初探——再谈沈有鼎先生卦序论 [A first exploration of the fractal studies of the Changes: a
  further discussion of Shen Youding's theory of the hexagram sequences]. *Zhouyi yanjiu* 周易研究
  2021(4): 31–36. Read in full 2026-08-15. Xing is Shen's principal expositor — he studied the two
  1936 papers in 1993 at Li Xueqin's request — so this is the closest thing to an authoritative
  modern reading of [Shen 1936](#shen1936).

  **It proposes "fractal Yi studies" as a way of *reading* Shen, and says so explicitly**: 因并无材料
  反映沈先生对分形的意见或了解 — "no material reflects Shen's opinion of or acquaintance with
  fractals." The three criteria offered (similarity/self-similarity of form; repetition/iteration in
  construction; unity of simplicity and complexity) are qualitative, and are loosened in the same
  breath — 不一定所有的分形都是典型的分形. A Hutchinson operator is written down but never
  instantiated: no maps, no contraction ratios, no attractor, no dimension, and the phrase is 视作
  ("if we view … as"). **All the claimed iteration is at the level of hexagram CONSTRUCTION
  (lines → trigrams → hexagrams), never at the level of the sequence.**

  **Load-bearing for scope:** Xing does **not** define 回互, 交错 or 顺布 — they appear once, as an
  undifferentiated list — and 抱, 插, 嵌 do not appear at all. He cites **no Shen material later than
  1936** (all quotations are footnoted to pp. 97–99 of the 1992 collected works). He counts and bounds
  nothing about orderings. So this paper neither collides with ROAE nor supplies the external
  formalisation that would make Shen's six named-but-undefined patterns testable — and, coming from
  the best-placed scholar writing 85 years later, it is meaningful evidence that no such definition
  exists.

<a id="huangpeirong"></a>
- **Huang Pei-jung 黃沛榮** (1985). "Zhouyi guaxu tanwei" 周易卦序探微 [A study of the Zhouyi
  hexagram sequence]. *Taida Zhongwen xuebao* 臺大中文學報 1 (Nov. 1985): 321–366. Free PDF from
  the NTU Chinese Literature department. A comprehensive philological survey of the received
  sequence's ordering principles and of the alternative sequences (Mawangdui, Jing Fang, *Yuanbao*,
  Jia Gongyan, Zhu Xi); endorses [Cui Shu](#cuishu)'s 純卦/交卦 skeleton with full block
  memberships (震艮 followed by 漸歸妹豐旅, p. 331); reviews the Leibniz/binary reading and
  explicitly denies it as the Yi's essence (僅屬數學原理之相通，而非義理之同源, p. 358); argues on
  philological grounds that the received sequence is the most primitive form. **No count or bound
  on orderings appears anywhere in the work.**
  — (2011). 《周易「骨幹卦」研究》 [Research on the "skeleton hexagrams" of the Zhouyi], National
  Science Council report NSC 98-2410-H-034-031 (Chinese Culture University; public PDF in the PCCU
  institutional repository). States the sixteen skeleton hexagrams' spacing regularity in the
  received order (mutual distances 4, 8, 16 — 皆為四之倍數) and argues deliberateness
  qualitatively (非偶然現象 — no model or count behind it); documents the skeleton lineage
  吳澄 → 崔述 → 沈有鼎 and reproduces [Shen 1936a](#shen1936)'s block-enumeration text via
  [Xing Wen 1996](#xingwen1996). Both works were read in full; the scope of this annotation is
  those two works (his 1998 book 《易學乾坤》 and a 2001 *Hanxue yanjiu* article remain unread).
  [analyzed]
<a id="zhang1994"></a>
- **Zhang Qingyu 张清宇** (1994). "Yitu de neihan-ge jieshi" 易图的内涵格解释 [An intension-lattice
  interpretation of the Yi diagrams]. *Zhexue yanjiu* 哲学研究 1994(3): 36–44. Origin of his
  intension-lattice program and the first appearance of the **K₄-orbit tally** of the 64 hexagrams
  under complement (错) and reversal (综): 32 错-pairs / 28 综-pairs / 8 自综 / 4 错综. The orbit
  *concept* ({x, x̄, x*, x̄*} as the minimal set closed under both operations) is developed in his
  1998 sequel ("Liushisi gua fangtu he Zhouyi guaxu fenxi" 六十四卦方图和周易卦序分析, *Zhexue
  yanjiu* 1998(7): 62–68, which credits Shen Youding 沈有鼎 and concedes it cannot fix the 48 散卦),
  and the *name* 错综不变组 plus a full secondary-hexagram solution arrive in 2000 ("Cuozong
  bubianzu he sangua guaxu jiegou" 错综不变组和散卦卦序结构, *Zhexue yanjiu* 2000(12): 68–72).
  A 2011 synthesis restates the whole programme in one place — "Zhouyi guaxu jiegou fenxi" 周易卦序
  结构分析 [An analysis of the structure of the *Zhouyi* hexagram ordering], *Bijie xueyuan xuebao*
  毕节学院学报 [Journal of Bijie University] 29(9) 总134 (2011): 60–66 (not *Zhexue yanjiu*, as an
  earlier private record had it): the 八宫图, the 20 错综不变组, 16 主卦 in six groups fixing the
  skeleton, 48 散卦 in fourteen groups (错综 / 跨篇 / 跨区 / 自综) with stated ordering principles that
  claim to fix every position, the total principle 以阳驭阴 credited to [Shen Youding](#shen1936).
  It repeats the tally (32 错 / 28 综 / 4 错综 / 8 自综; 上篇 12 综 pairs + 6 自综, 下篇 16 + 2) that
  grounds the canonical "16" below. Same character as the 1998/2000 work — rational reconstruction
  of the one received order, no enumeration, no ceiling, no group on orderings. [2011 paper read in
  part from the extracted text — header, abstract, the tally and 主卦/散卦 passages, the
  references; not end to end]
  The 1994 paper has no 卦序 content; his later ordering work is rational reconstruction of the single
  received sequence — no enumeration of admissible orderings, no ceiling, no group on orderings, no
  formal verification. His group action is hexagram-level (K₄, orbit size ≤ 4), distinct from TR-5's
  ordering-level S₄/B₃ action (orbit size 24/48). Canonical fact from his tables: the lower canon
  has **16** 交综 pairs (a circulating "17" is an OCR error; 28 total 综 − 12 upper = 16).
  [analyzed]
<a id="jiaoxun"></a>
- **Jiao Xun 焦循** (1763–1820). *Yi tulüe* 《易圖略》 [Outline of Yi diagrams], 8 juan; in 《焦氏叢書》.
  Free: `https://ctext.org/wiki.pl?if=gb&chapter=953240`.
  A Qing mathematician's systematic *Yi* apparatus, and the source that names and separates the two
  trigram exchanges behind the **rival group action** this project measures King Wen against (the group
  itself uses 虞翻's 兩象易, not his 八卦相錯; see *(iii)*, corrected 2026-09-24). Three items bear on us:
  *(i)* **旁通 = complementation.** 《易圖略》卷一 旁通圖 tabulates all 32 complement pairs, credited by
  him to 虞翻.
  *(ii)* **He composes the two operations.** 卷六〈原序第三〉: 「**反對旁通四卦交互，如九數之維乘**」 —
  reversal and complementation, four hexagrams interlocking, "like the cross-multiplication of the
  nine numbers" — with worked quadruples 屯蒙鼎革, 豐旅節渙, 賁噬嗑困井, 蹇解睽家人, 小畜履謙豫,
  **all five verified as exact ⟨錯,綜⟩ orbits** — reproduce with
  `python3 verify.py --check-classical-groups` (`JIAOXUN_WORKED_QUADRUPLES_ARE_EXACT_ORBITS=5/5`). But he gives no general line-rule for 反對 (instances
  only), no enumeration and no orbit census: the quadruple is a hermeneutic bridge (比例), not a
  classification. **[Wu Cheng](#wucheng) does all of that, 500 years earlier.**
  *(iii)* **八卦相錯 is a DIFFERENT operation**, not complementation — 卷四 八卦相錯圖, a binary
  operation exchanging the lower trigrams of two hexagrams, from 說卦傳. He separates it from 虞翻's
  兩象易 explicitly: 「此與相錯似近，而非」. **The group ⟨complement, trigram-swap⟩ that
  `python3 verify.py --check-classical-groups` measures is therefore NOT generated by 八卦相錯:** its swap is the
  within-hexagram exchange, which is 兩象易. That group is an exhaustive partition of the 64 into 20
  orbits with the SAME size profile as ⟨錯,綜⟩ (8 of size 2, 12 of size 4) — yet King Wen respects it only
  24/64, against 64/64 for ⟨錯,綜⟩. Jiao's part in that measurement is the distinction itself: he names
  both operations and keeps them apart. No source cited here assembles complement and 兩象易 into this
  group. ⚠ **[CORRECTED 2026-09-24 (Q-760) — this passage said the ⟨complement, trigram-swap⟩ group is
  generated by 八卦相錯 and called the rival group "his", contradicting the sentence before it, which
  records that 八卦相錯 exchanges trigrams between two hexagrams and that Jiao separates it from 兩象易.
  The orbit census and the 24/64 are unchanged; only the attribution moves, to [Yu Fan](#yufan)'s
  兩象易. Adjudicated by Fable (Codex V3A-061#2).]**
  ⚠ **Not obtained:** 《易通釋》20卷, the fuller work 《易圖略》 abridges, where he may work the
  quadruples harder. Scans only, OCR unusable. [analyzed] [卷六〈原序第三〉, the five quadruples and 卷一 旁通圖 checked on a scan of the print; the 卷四 八卦相錯圖 passage and the sentence on 兩象易 are from an online transcription and have not been checked on the print] (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)

<a id="laizhide"></a>
- **Lai Zhide 來知德** (1525–1604; the birth year is also given as 1526 in some sources — this repository uses 1525 throughout, following Schulz 1982). *Zhouyi jizhu* 《周易集註》, 卷首上/下. Free:
  `https://ctext.org/wiki.pl?if=gb&chapter=339923` (definitions) and `chapter=670057` (the tables).
  **The Ming source that fixed the modern vocabulary**: 「**錯者，隂陽橫相對也；綜者，隂陽上下相顛倒
  也**」 — 錯 is complementation, 綜 is reversal, both by explicit line rule. 卷首下 carries a
  **complete 64-row table** giving 錯 for every hexagram and 綜 for each of the 56 that has one. He is
  **more complete than [Cui Shu](#cuishu) on the degenerate cases**, naming all four orbits where
  complement coincides with reversal: 「否泰既濟未濟…歸妹漸隨蠱…此八卦**可錯可綜**」.
  **But he never composes the two.** His table contains no 錯綜 compound, and he presents the
  operations as **two side-by-side diagrams** (「伏羲圓圖相錯圖　文王序卦相綜圖…因此將二圖並列之」) —
  two attributes per hexagram, never a four-element set, never a size. **That is exactly the line
  between Lai Zhide and the sources that do compose the two**, and it is why the composition is not ceded
  to Lai Zhide. It is ceded to [朱元昇](#zhuyuansheng), complete by 1270, not to
  [Wu Cheng](#wucheng) — the latter retains the count and the operational phrasing (narrowed 2026-09-01;
  see the [朱元昇](#zhuyuansheng) entry).
  Corroborated by a hostile contemporary: 黃宗羲《易學象數論》 objects that 來知德 「於頤、過八卦相反之
  外取反對者，而**亦復錯之**」 — an objection that is itself evidence the practice was conspicuous.
  Cited by [Li Shangxin 2002](#lishangxin2002) as his source for both definitions.
  *(Added 2026-08-16 — surfaced while testing whether [Cui Shu](#cuishu)'s claim that the joint use
  was rare could be sustained. It cannot.)* [analyzed]

<a id="wucheng"></a>
- **Wu Cheng 吳澄** (1249–1333). *Yi zuanyan waiyi* 《易纂言外翼》, juan 1, 〈卦對第二〉
  [Hexagram pairing, chapter 2]. In the *Siku quanshu*; the work was lost after the Ming and
  reconstructed from the 《永樂大典》 in 1781. Free: `https://ctext.org/wiki.pl?if=gb&chapter=974228`
  and `https://zh.wikisource.org/wiki/易纂言外翼_(四庫全書本)/卷1`, which agree character-for-character.
  **⚠ SUPERSEDED AS "EARLIEST" ON 2026-08-16, THE SAME DAY IT WAS WRITTEN — SEE
  [朱元昇](#zhuyuansheng) BELOW.** This entry previously read "the earliest source we have found with
  the complete ⟨錯, 綜⟩ orbit decomposition of all 64." **朱元昇《三易備遺》卷八, complete by 1270
  (Southern Song), has the same decomposition roughly forty years earlier.** The hedge "we have
  found" was doing real work and it is why this correction is a narrowing rather than a retraction —
  but the sentence is now replaced.
  **What Wu Cheng retains is the COUNT and the operational phrasing**, which 朱元昇 does not give:
  Verbatim: 「**卦畫奇偶正對，二篇共二十對**…
  **正對不反易者四**…**正對兼反易者四**…**反易取正對者十二**…共四十八卦。」 That is **12 classes of
  four plus 8 classes of two = 20 classes covering all 64** — exactly the orbit structure of the
  four-group, with his three classes corresponding precisely to the three stabiliser types:
  正對不反易 = reversal acts trivially (乾坤·坎離·頤大過·中孚小過), 正對兼反易 = complement equals
  reversal (泰否·隨蠱·既濟未濟·漸歸妹), 反易取正對 = trivial stabiliser (the twelve quadruples).
  **Independently re-derived**, not taken from a summary: his 20 classes decoded to King Wen numbers
  and checked against orbits computed from this repository's own bit operations — zero mismatches,
  all 64 covered exactly once, and the class set is identical to the true orbit set. Reproduce the
  orbit arithmetic with `python3 verify.py --check-shen-orbits` for the sixteen-hexagram subset;
  the full-64 check is the same computation over all orbits.
  **It is the concept, not a coincidence of extension.** 「反易取正對」 is literally the composition of
  the two operations. He defines 正對 at the **line** level — 「卦畫**奇偶**正對」, 「此各卦**竒偶二畫**
  之對」 — and then explicitly contrasts it with the **trigram**-level operation, 「此各卦**上下二體**
  之對」, drawing the very distinction that separates a genuine line-operation grouping from a set that
  merely coincides. He also gives a **second, different** group in the same chapter — under
  ⟨reversal, trigram-swap⟩ he counts 「共**十八對**…純卦八…不與」, which is exact.
  Authenticated by his own 小序 via the 四庫 提要: 「二曰卦對，**以奇偶反易成二卦**」. His
  不反易/兼反易/反易取正對 vocabulary extends 邵雍's 不易/反易 pair (see [#shaoyong](#shaoyong));
  the terminological continuity is noted without inferring structural descent.
  **⭐ His degeneracy classes are not decorative — they exactly characterise a modern result.** Of the
  **3.845×10⁴⁶** involutions on the 64 hexagrams with eight fixed points, **exactly 70** reproduce
  King Wen's adjacent-pair structure, and **the hexagrams where that 70-fold freedom lives are
  precisely Wu Cheng's two degenerate classes** — his 正對不反易者四 (the 8 self-reverse) plus his
  正對兼反易者四 (the 8 where complement coincides with reversal). All 70 agree with reversal
  elsewhere, so they are **one rule under 70 labellings**: "fixed point" versus "swapped pair" is a
  vacuous distinction on his sixteen — the 8 where the two operations coincide and the 8 self-reverse hexagrams, which reversal fixes (Codex final review, F03-001#10).
  Reproduce with `python3 verify.py --check-classical-groups`.
  **What this leaves us.** The orbit decomposition itself is ceded to [朱元昇](#zhuyuansheng)
  (complete by 1270), with Wu Cheng retaining the count and the operational phrasing — the same narrowing
  this entry records at its head, applied here too (2026-09-01). **Nothing in Wu Cheng
  — or in [Cui Shu](#cuishu), 焦循, 來知德 or [Kong Yingda](#kongyingda) — counts ORDERINGS.** They
  classify the 64; this project counts arrangements of them subject to constraints, which is a
  different object. **⚠ Scoped 2026-08-16: that is a statement about those five authors, NOT a survey
  result. ⚠ Updated 2026-08-28 and 2026-08-29 — the limits recorded here have since been
  discharged.** A prior-art search designed for the ordering-count question was run on 2026-08-16;
  the two papers named here as unread — 王俊龍 on the mathematical regularity of the received
  hexagram order, and 管小思 on what its journal's English title renders as a "structural
  mathematical model of the hexagrams' sequence" (序結構: an order-structure among eight behavioural
  states; the paper never mentions the received order) — have both been read, as has every other obtainable paper by either author, and **the adjudication of
  the full 2026-08 acquisition round is now published in this file** (2026-08-29): see
  §"[The 2026-08 prior-art acquisition round](#acquisition-2026-08)". The sentence above still
  means exactly what it says — a statement about those five classical authors — and must not be
  widened into "no one counts orderings": the published entries record closed-form counts of
  simply-constrained ordering spaces in the modern literature ([Huang Shisheng
  1997](#huangshisheng1997), after 沈宜甲/董光璧; [Chen Zhuangwei 2007](#chenzhuangwei2007)).
  Residual unread items are flagged in that section's preamble; the last item by a named author
  (王俊龍 2007, in 劉大鈞 ed. 大易集釋, pp. 812–836) was read in full on 2026-10-10. (This file carried a misspelling of 管小思's
  name until 2026-08-28; see [CORRECTIONS.md](CORRECTIONS.md).) See [TR5](../reports/TR5_SYMMETRY.md) and
  [KING_WEN_PROVENANCE.md](KING_WEN_PROVENANCE.md).
  *(Added 2026-08-16. Recorded plainly: this repository already cited Wu Cheng — for 〈卦統第一〉, via
  Nielsen — and never opened 〈卦對第二〉, the next chapter of the same book. The miss originated at
  Nielsen's* Companion *pp. 57–58 and 199, where 反易卦 was filed under "other transforms".
  Corrections welcome.)* [read from two independent transcriptions]

<a id="zhuyuansheng"></a>
- **Zhu Yuansheng 朱元昇** (d. c. 1273). 《三易備遺》卷八. Southern Song; 四庫提要 dates the work
  「**咸淳庚午〔1270〕備遺成帙**」, submitted to the throne by 家鉉翁 with a 進書狀 of 咸淳八年 (1272).
  Free on ctext and 維基文庫 (四庫本), which agree on the passage below.
  **⭐⭐⭐ THE EARLIEST SOURCE WE HAVE FOUND WITH THE COMPLETE ⟨錯, 綜⟩ ORBIT DECOMPOSITION OF ALL 64,
  and the deepest cession this project makes.** He first isolates the sixteen hexagrams where the
  先天 (complement) and 後天 (King Wen textual) pairings coincide, then asks
  「**餘四十八卦之對不同，何也？**」 — and answers with **twelve quadruples, each written under BOTH
  operations at once**: 「**先天屯對鼎、蒙對革；後天屯對蒙、鼎對革**…」 (×12, covering all 48), followed by
  the degeneracy split 「至於**乾坤頤大過中孚小過坎離八卦，不可得而反對**；**泰否隨蠱漸歸妹既濟未濟八卦，
  可得而反對，亦可得而變對**；總十六卦。」 **He names both operations distinctly — 反對 = reversal,
  變對 = complement.**
  **Independently validated, and reproducible: `python3 verify.py --check-zhu-yuansheng`.** His
  twelve groups are transcribed there as King Wen numbers with the 先天 and 後天 pairs kept
  SEPARATE, so each half of each line is tested on its own against this repository's own bit
  operations. All twelve quadruples were checked — every 先天對 is a true complement pair, every 後天對 a true reversal pair, the 48
  quadruple members are disjoint from the 16, and 12×4 + 8×2 = 64 exactly. Two separate
  transcriptions carry the passage, which together with the arithmetic makes transcription error
  effectively impossible.
  **Why this is a composition and not a table.** The test applied throughout this repository: *two
  attributes per hexagram is not a composition; one structure of four is.* Each line takes a
  complement pair and gives its reversal partners **on the same four elements**, so {屯 蒙 鼎 革} is a
  4-set closed under both operations, written as such. That is what separates this from
  [Lai Zhide](#laizhide), who tabulates both operations across all 64 and never composes them.
  **What is left to [Wu Cheng](#wucheng), c. 1310s:** the **count** (二十對; 反易取正對者十二) and the
  operational phrasing. 朱元昇 displays the twelve; he does not count them, give the 上下篇
  distribution, or state the composition as an operation. **Wu Cheng nowhere cites 朱元昇** — he was 21
  in 1270 — so his statement may be independent, but independence is not priority.
  **The completeness of Zhu Yuansheng's twelve four-hexagram groups is also recorded in modern
  scholarship** *(added 2026-08-29)*: [Liu Yongkun 刘永昆 (2024)](#liuyongkun2024) enumerates all
  twelve and counts the resulting partition of the 64 as twenty groups (二十组), on the basis of
  Zhu's 《六十四卦先后天变反对图》 — stated philologically, with no group-theoretic apparatus —
  and [Wang Lindong 王林棟 (2024)](#wanglindong2024) quotes Wu Cheng's counted form (二十對) (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) and
  explicates the two-or-four dichotomy. (The twelve quadruples and the 12×4 + 8×2 = 64 partition
  they corroborate are the same objects `python3 verify.py --check-zhu-yuansheng` validates.)
  *(Found 2026-08-16 by a prior-art sweep designed for this question — unlike the other cessions
  recorded here, which arrived incidentally. A disclosed gap remains: 張行成《易通變》卷三–四十 appears
  undigitised everywhere and is formally unchecked.)*

<a id="yuyan"></a>
- **Yu Yan 俞琰** (1258–1314). *Zhouyi jishuo* 《周易集說》, 周易上下經說; *Du Yi juyao* 《讀易舉要》 卷三–四.
  文淵閣四庫全書本. Composition date of the passages cited **not determined** — he revised his *Yi* works
  across c. 1284–1310s, and the only dating we hold is [Xie Xiangrong 2005](#xiexiangrong2005)'s label
  「宋俞琰(1258–1314)」; it does not affect priority, since 朱元昇 precedes him on everything he states.
  **Cited for one passage, held in print as quoted by Xie (2005, p. 19) from 上下經說:** 「卦有對體，有覆體。
  何謂覆體？屯倒轉為蒙、需倒轉為訟之類是也。何謂對體？乾、坤、坎、離、頤、大過、中孚、小過相對而不可覆者是也。餘皆一卦倒轉
  為兩卦。故上經卦三十，約之則十八；下經卦三十四，約之亦十八。」 — both line operations named (對體 = complement, 覆體 =
  reversal), the exact eight non-reversible hexagrams, and the 18 + 18 count of figures per canon. All three
  were checked against this repository's own bit operations on 2026-08-20: the eight are KW {1, 2, 27, 28, 29,
  30, 61, 62}; the upper canon's 30 hexagrams condense to 18 figures and the lower's 34 to 18, exactly.
  **What he does not do — and this is why he is cited, not ceded to.** The two relations sit side by side and
  are never composed: 「反體覆體皆原於先天圖卦位之相對」 (周易集說, transcribed 2026-08-16 from two online
  transcriptions — ctext and 維基文庫 — in one pass, not re-inspected) grounds both in 先天圖 position; there is
  no quadruple, no orbit, and no count of arrangements. He fails the composition test that
  [朱元昇](#zhuyuansheng) passes (see HISTORY.md, [the cession-wave entry](HISTORY.md#2026-08-1516--the-cession-wave--the-deepest-attribution-work-this-project-has-done) and [the month's summary](HISTORY.md#2026-08-0808-30-the-month-the-project-spent-subtracting--a-cession-chain-a-publication-freeze-and-a-class-of-checks-that-report-clean-without-having-looked)). Nothing he states is his
  first: the eight-list is [孔穎達](#kongyingda)'s (648), the 18 : 18 count belongs to the 張行成/朱熹 lineage
  ([Shao Yong](#shaoyong) for the 8 + 28 = 36 count), and the joint decomposition to
  [朱元昇](#zhuyuansheng)/[吳澄](#wucheng). He does precede this project on the restatement of all three, which
  is the priority [HISTORY.md](HISTORY.md) records. Two further data points, both second-hand: 讀易舉要 卷四 on
  頤大過互乾坤 / 中孚小過互大坎 reads 互 as nuclear trigrams, not reversal (cited by Li Shangxin 1999, his ref [13];
  an earlier reading of it here as 互覆 was corrected on audit), and 讀易舉要 卷三 rejects the 革 = 49 / 大衍
  correspondence 「此皆偶合耳，聖人作《易》果如是乎？」 (per [Li Shangxin 2000](#lishangxin2000), p. 58, which prints it in simplified characters, normalised here; quotation page-checked 2026-10-08). Counts
  nothing. *(Added 2026-09-05. Flagged on 2026-08-16 as "orbit-adjacent classical prior art we do not currently
  cite anywhere", re-flagged 2026-08-20, named in HISTORY.md from 2026-08-29 — and without an entry here until
  this date.)* [NOT obtained as a text; the 上下經說 passage held in print via 謝向榮 2005 p. 19 and verified
  arithmetically; 周易集說 read once online, NOT in full; 讀易舉要 卷三–四 known through
  李尚信 1999/2000 only]

<a id="cuishu"></a>
- **Cui Shu 崔述** (1740–1816). "Yi gua ci tu shuo" 〈易卦次圖說〉, in *Yi gua tu shuo* 《易卦圖說》
  (one of three essays therein); in 《崔東壁先生遺書》 / 《崔東壁遺書》. Editions: 陳履和 東陽 printing,
  colophon 道光四年 = **1824** (composition ≤1816); 群學社《崔東壁集》 1928; 上海古籍 1983 (顧頡剛 編訂).
  **Read from the print 2026-08-16** — Kansai University 内藤文庫 IIIF scan, public domain, open, no
  login: `https://www.iiif.ku-orcas.kansai-u.ac.jp/books/202252574` (leaves at images
  `L21--1-589-14-0093`…`-0096`); ctext transcription `https://ctext.org/wiki.pl?if=gb&chapter=917813`
  agrees character-for-character on every load-bearing sentence.
  **⚠ SUPERSEDED as "earliest" the same day — see [Wu Cheng](#wucheng), c. 1300, who has the
  COMPLETE 20-orbit decomposition of all 64 — and who is himself superseded as earliest by
  [朱元昇](#zhuyuansheng), complete by 1270 (narrowed 2026-09-01: a supersession must not re-publish a
  stale priority under the authority of a correction). Cui is an INDEPENDENT REDISCOVERER of a subset**, and
  creditably so: 《易纂言外翼》 was lost after the Ming and only reconstructed from the 永樂大典 in
  1781. ⚠ **[CORRECTED 2026-09-01 — that date was given here as the reason Cui almost certainly could not
  have read Wu Cheng. It does not support the conclusion, and it points the other way: this entry dates Cui
  1740–1816 with composition ≤1816, so the 1781 reconstruction precedes his death by thirty-five years and
  precedes the latest possible composition date by the same margin. Nothing cited establishes a composition
  date before 1781, and nothing addresses circulation or access, so **access cannot be excluded on
  chronology**. The hedge made this worse rather than better, since it read as though the chronology had
  been checked. What independence actually rests on is internal to the text: Cui names no predecessor at
  all — only 先儒 — and his vocabulary (平對 / 反對) is neither Wu Cheng's (正對 / 反易) nor the 錯 / 綜
  pair. That is evidence he had not surveyed, which is weaker than a demonstration that he had no access,
  and it is stated here as the weaker thing. The [朱元昇](#zhuyuansheng) entry carries a clean model for
  the distinction: an arrival recorded as independent but not prior.]**
  **He groups hexagrams by BOTH operations, defining each by an explicit line rule.** 「何謂平對？陰陽之爻互易者也。何謂反對？上下之爻互易者也。」 — 平對 = invert
  all six lines (= 錯 / 旁通), 反對 = turn the hexagram over (= 綜 / 覆). He then forms the
  four-element sets and **states their sizes**: 「震與巽平對而反對則艮也；兌與艮平對而反對則巽也。
  **兩體而四卦具焉，故四卦乃當乾坤之兩卦。**」 His diagram 「純卦交卦綱領之圖」 prints each hexagram's
  反對 **physically upside down** beneath it, annotating each row 「兩卦仍為兩卦」 or 「兩卦化為四卦」.
  He recovers all three stabiliser types correctly: 有平對無反對 (乾坤, 坎離), 平對即反對 (泰否,
  既濟未濟), and 有平對有反對 (震艮巽兌, 咸恆損益).
  **Scope, and it is the limit that matters:** he applies this only to his sixteen 主卦 — **6 of the
  20 orbits, 16 of 64.** He never carries 平對/反對 through the remaining 48 (「至散卦之排列，崔氏未詳
  其故」, Shen's words), and never notices that 頤/大過, 中孚/小過, 隨/蠱 and 漸/歸妹 are size-2 orbits
  inside his 散卦 — he files 漸歸妹 under 震艮. **The full 12 + 8 decomposition of all 64 is not in
  Cui.**
  **This project claims no priority for grouping by both operations** — that belongs to
  [朱元昇](#zhuyuansheng), complete by 1270, with [Wu Cheng](#wucheng) (c. 1300) contributing the count
  and the operational phrasing, and Cui an independent rediscoverer c. 1800. ⚠ **[CORRECTED 2026-09-01 —
  four sentences in this file still ceded the priority for grouping by both operations to Wu Cheng: this
  one, one in the [Lai Zhide](#laizhide) entry, one in the [Wu Cheng](#wucheng) entry, and the supersession
  marker a few lines above — the last being the worst of the four, because it re-published the stale
  attribution as the content of a correction. The 2026-08-16 narrowing that installed 朱元昇 as earliest
  reached only the head of the Wu Cheng entry. All four now name 朱元昇. Nothing said about what Wu Cheng
  does contribute is withdrawn, and this file's finding that his statement may be independent while
  independence is not priority is unchanged.]** Reproduce the arithmetic — the six groups on the sixteen ARE the six K₄ orbits — with
  `python3 verify.py --check-shen-orbits` (reads no files); the same check covers both Cui and
  [Shen 1936](#shen1936), because **their sixteen and their six groups are identical**, which is why
  Shen wrote 「近讀崔東壁遺書易卦次圖說，乃與予說不謀而合」. Their *epistemic status* differs — see
  that entry.
  ⚠ Cui's remark that the joint use was uncommon in his day — 「反對人多言之，而**平對則罕有及者**」
  — **must NOT be quoted as evidence of novelty: earlier instances exist** (Codex final review, F03-001#4): 虞翻 (c. 220),
  [Kong Yingda](#kongyingda) (648, 非覆即變, in the 十三經注疏), [Wu Cheng](#wucheng) (c. 1300) and
  Lai Zhide 來知德 (c. 1600, a complete 64-row table of 錯 and 綜) all precede him. It survives only
  as a remark about his own coinages 平對 / 交卦. His text names no predecessor at all — only
  「先儒」 — so it is best read as evidence he had not surveyed. He uses **neither** 錯/綜 nor 變/覆. *(Added 2026-08-16. A prior secondhand report that this text is "a generation/classification
  chart, not the King Wen ordering" was answering about ORDERING; the essay opens
  「上經何以三十卦也？下經何以三十四卦也？」 and the grouping by line operations is its core. Our earlier
  note giving an "1817 woodblock" is corrected to the 1824 colophon.)* [read from the print]

<a id="ma2001"></a>
- **Ma Chengyuan 馬承源** (ed.) (2001). *Shanghai bowuguan cang Zhanguo Chu zhushu (yi)* 《上海博物館藏戰國楚竹書
  （一）》 [Warring States Chu bamboo manuscripts in the Shanghai Museum, vol. 1]. Shanghai: Shanghai Guji
  Chubanshe, Nov 2001 (2001年11月第1版, 第1次印刷). ISBN 7-5325-3014-0. Contents: 序 (陳燮君), 前言 (馬承源), 凡例,
  colour plates, and 釋文考釋 for 孔子詩論 (馬承源), 緇衣 (陳佩芬, pp. 169–214), 性情論 (濮茅左, pp. 215–301).
  Cited for its **凡例** — the series' editorial conventions, published once, here, and never restated (vol 2,
  Dec 2002, carries no 序, 前言 or 凡例; none is recorded for vol 3). Four items bear on the manuscript-symbol
  literature. **Item 二:** every slip is published as a 3.65× enlarged 彩色圖版 — colour plates are house practice
  from 2001, so an absence of red on a vol 1 or vol 2 plate is an absence in the printed artefact, not a print
  limitation. **Item 七:** the 釋文 reproduces 「重文符、合文符、墨釘、墨節、墨鈎等墨標符」 as they stand — 墨釘 is the
  series' own category for ink-blob marks, so [Kondō 2005](#kondo2005)'s 「所謂的墨釘符號」 for the 周易's head and
  tail marks invokes a house category, not an outside one; every term in that vocabulary is 墨- (black), and red is
  not anticipated by it even though the 序 in the same volume already mentions 紅. **Item 六:** securely restored
  characters are set inside black rectangles — a restoration marker that any tally of "black boxes" in a 釋文 must
  exclude. **Item 十:** 「本書分別邀請不同的作者注釋，個別文字…未作統一」 — non-uniformity between annotators is explicit,
  so one editor's apparatus can be his own inside the house frame. The 前言 gives the acquisition history (Hong Kong,
  1994; 1,200+ slips; 「執筆者有十餘人」) and an AMS date printed only as 「戰國晚期」, with no number.
  **Scope of our reading:** the front matter in full from photographs (序 4 pp., 前言 4 pp., 凡例 2 pp., 目錄, 版權頁),
  one colour plate (a 排序圖版 of 孔子詩論), and pp. 169, 171–176, 215 and 217–220 (see [Chen Peifen 2001](#chenpeifen2001), (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)
  [Pu 2001](#pu2001)); the plates were paged by the operator for red pigment, not measured. Cited for these pages
  and for the conventions only. [front matter read in full from photographs;
  plates spot-checked by eye, not measured; the volume's 釋文考釋 NOT read beyond the pages named]

<a id="chenxiejun2001"></a>
- **Chen Xiejun 陳燮君** (2001). "Xu" 序 [Preface]. In [Ma Chengyuan (ed.), 上博（一）](#ma2001), 序 pp. 1–4
  (separately paginated), Nov 2001.
  A museum director's preface surveying the collection. Its paragraph on the 周易 (p. 2) is **the earliest dated
  print statement in our record of the red/black apparatus and of its interpretation**: 「竹簡中所出現的紅、黑六種標號，
  爲歷史文獻中首見。這些標號反映了陰陽轉換、互爲因果的易學理論」 — six forms, a first-in-the-record claim, and the
  陰陽 reading, two years before [Pu 2003](#pu2003) 附錄二. The same paragraph gives 58 slips, ~1,800 characters, 44 cm,
  three cords and 「三十五卦」 (the 2003 count is 34; the discrepancy is not resolved here), and attributes 恆先 to the
  周易's scribe (「書體和《周易》相同，當爲同一人所書」).
  **Three things this entry carries together, and they must not be separated.** *(i) Earliest in our record, not
  established as earliest published.* [Chen Renren 2005](#chenrenren2005)'s footnotes name pre-publication items we
  do not hold — 廖名春, *Zhouyi yanjiu* 2000(3), written from the two exhibited slips 豫 and 大畜 (which carry a black
  block and a bare 匚, not the six forms), and 文匯報 reportage of 1999-01-05/06, 1999-01-14 and 2000-08-16 (施宣圓,
  front page). The 1997–1999 items on the CUHK 睽 fragment cannot carry it: that fragment is mid-hexagram text, where
  no symbol sits. *(ii) Not an independent witness.* 濮茅左, later the 周易's editor, was already working on it in 2001 — (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) his own 說明 in
  this volume (p. 218) cites the 周易's hand, and 陳佩芬 (p. 174) cites a 周易 graph — so the 序's figures and reading
  are the team's working results printed under the director's name. Treat 序 2001 and 濮 2003 as **one source
  printed twice**: the interpretive frame first, the argument second. For a circularity audit that order matters —
  the reading was public before the evidence for it was — but it is not a priority trophy for anyone. *(iii) The
  same-hand line is downstream.* [Pu 2001](#pu2001), p. 218, attributes 性情論, 周易 and 恆先 to one hand; the 序
  repeats the narrower pair and adds no method. Cite this entry for any dating of the interpretation or any
  frame-before-argument statement; never as a second attestation of 濮.
  [序 read in full from photographs; the 1999–2000 items NOT obtained]

<a id="pu2001"></a>
- **Pu Maozuo 濮茅左** (2001). "Xingqing lun: shiwen kaoshi" 性情論 釋文考釋. In [上博（一）](#ma2001), pp. 215–301
  (說明 pp. 217–219; 考釋 from p. 220).
  The same editor's treatment of an ordinary text two years before the 周易, cited as **the baseline for what his
  2003 apparatus adds**. The 說明 gives the census (1,256 characters, 重文 13, 合文 2, 40 slips + 5 fragments, ~57 cm),
  a hand judgement (「書體工整、嚴謹，字距劃一」), a layout argument that slips 1, 40 and 41 were recopied in a second
  pass, and one paragraph on the marks (p. 219): 「本篇墨標有三種：一、墨釘六十三個，這些墨釘功能相當於我們今天的句讀；二、
  墨節六個，墨節用以標示章節、段落…；三、墨鈎一個，墨鈎下留白，表示整篇文章結束。但總體而言，使用界線還不是十分規範，句讀符也
  時有脫漏」 — three house kinds, instance counts, one punctuational function each, an irregularity judgement. The
  釋文 (p. 220) sets each 墨釘 as a silent black ■; the 考釋 does not mention them. Against this baseline, and against
  [Pu 2002](#pu2002), his 2003 周易 說明 adds colour, composition from primitives, a glyph key, coined 首符/尾符, a
  per-unit format, a novelty claim for the symbols, the 彩版爲準 disclaimer, a symbols appendix, a structural
  hypothesis and per-symbol prose, and drops the counts and the irregularity judgement. What that licenses is one
  sentence — the 周易 apparatus was unusual to its own editor; it is not evidence that his reading of it is right.
  **Also the primary source of the same-hand attribution.** p. 218: 「屬此類書體的還有上海博物館所藏竹書《周易》、《恆先》，
  當爲同一人書寫」 — a 書體-class judgement with no stated method, repeated in narrower form by the 序
  ([Chen Xiejun 2001](#chenxiejun2001)), made routinely in this series ([Chen Peifen 2001](#chenpeifen2001) says the
  same of 緇衣), and contradicted for the 周易 by [Fang Zhensan 2005](#fangzhensan2005)'s two hands. Not to be used as
  a premise.
  **Scope of our reading:** the 說明 (pp. 217–219) in full and the first 考釋 page (p. 220), from photographs;
  pp. 221–301 not read. [說明 read in full; 考釋 p. 220 only; pp. 221–301 NOT read]

<a id="chenpeifen2001"></a>
- **Chen Peifen 陳佩芬** (2001). "Ziyi: shiwen kaoshi" 緇衣 釋文考釋. In [上博（一）](#ma2001), pp. 169–214 (說明
  pp. 171–173).
  Cited as **the ordinary unit-marking baseline of the same volume, by a second editor.** Her marks paragraph
  (p. 171): 「分章符，《緇衣》篇簡文均以「子曰」爲各章起首，在最末一字下設一墨釘，示該章結束，緊接下章簡文。本篇共有二十三章，
  均有相同的分章符號」, with 重文符 and 合文符 as short strokes at the lower right. So: 23 chapter units, each closed by
  a black 墨釘 with no 留白 after it, one hand (「由一人書寫，字體風格完全一致」), typeset as a silent black ■ (pp. 174,
  176). Two consequences. The black ■ in a 釋文 of this series is house convention from 2001, used by both vol 1
  editors and by her again in 2002 (昔者君老, 上博（二）p. 246), so a black ■ in the vol 3 周易 釋文 is not itself
  evidence of anything unusual — what is new there is the red glyph and the 匚 composite. And 墨釘 is polysemous
  inside the volume: her 墨釘 is a chapter closer, [Pu 2001](#pu2001)'s 墨釘 is 句讀 and his 墨節 the chapter mark — the
  凡例's item 十 non-uniformity at the level of vocabulary, which is why [Kondō 2005](#kondo2005)'s 「所謂的墨釘符號」
  names a shape-class, not a function. (In this volume 墨鈎 is the end-of-text mark; her chapter closer is not one.)
  She also cites a 上博 周易 graph on p. 174 (「上博簡《周易》篇作『𢈘』」) — the 周易 was being read closely by the team
  in Nov 2001.
  **Scope of our reading:** the 說明 (pp. 171–173) and the first 考釋 pages (pp. 174–176), from photographs; the rest
  of the chapter — including whether the final slip carries a 篇尾 mark — not read.
  [說明 and pp. 174–176 read in full; pp. 177–214 NOT read]

<a id="pu2002"></a>
- **Pu Maozuo 濮茅左** (2002). "Min zhi fumu: shiwen kaoshi" 民之父母 釋文考釋. In Ma Chengyuan 馬承源 (ed.),
  *Shanghai bowuguan cang Zhanguo Chu zhushu (er)* 《上海博物館藏戰國楚竹書（二）》 [vol. 2]. Shanghai: Shanghai Guji
  Chubanshe, Dec 2002; from p. 149 (說明 pp. 151–153).
  **The midpoint between [Pu 2001](#pu2001) and [Pu 2003](#pu2003)**, read as the falsifier of the "reaction"
  reading of his 2003 apparatus: had this 說明 already carried the 2003 moves, that apparatus would be an editor's
  method maturing, not a response to the 周易. It does not carry them. The 說明 keeps the 2001 frame — census
  (14 slips, 397 characters, 重文 3, 合文 6), cord and margin metrics, a hand description (「書寫端正，運筆頗具特色，橫多
  露鋒…」), a scribal-error note (slip 11), a four-way comparison with 禮記·孔子閒居 and 孔子家語·論禮 — and describes
  the text's one mark in the house term: 「篇尾有墨鈎，墨鈎下全部留白」 (p. 151). Nine of the eleven 2003 moves have no
  counterpart; one — a dedicated 附錄 — is present as a device (「參見本篇《附錄》」, p. 152, on the 「五起」 order, a
  textual subject), so the 2003 symbols appendix is a house device turned to a new subject; one — per-slip 考釋
  prose — is unchecked (p. 154 not photographed). His novelty rhetoric is habitual here too (「秦『焚書』之前…原序」), so
  what is new in 2003 is its object, not the register. No same-hand claim is made or repeated for this text.
  **Scope of our reading:** the 說明 (pp. 151–153) in full from photographs; the 考釋 and the 附錄 not held.
  [說明 read in full; 考釋 and 附錄 NOT held]

<a id="pu2003"></a>
- **Ma Chengyuan 馬承源** (ed.), **Pu Maozuo 濮茅左** (transcription and commentary) (2003).
  *Shanghai bowuguan cang Zhanguo Chu zhushu (san)* 《上海博物館藏戰國楚竹書（三）》
  [Warring States Chu bamboo manuscripts in the Shanghai Museum, vol. 3]. Shanghai: Shanghai Guji
  Chubanshe. ISBN 7-5325-3637-8.
  Publishes the **earliest known *Zhouyi* manuscript** (c. 300 BCE): 58 bamboo slips covering 34 of
  the 64 hexagrams. Its distinctive feature is a set of red and black symbols at the head and tail
  of each hexagram unit — Pu's terms 首符 / 尾符 — which he counts as six forms (p. 251, 「其形式有六種」;
  說明 p. 134: 红■, 黑■ and a bare 黑匚, and three composites of block, small block and bracket in the
  two pigments). **That count is a classification choice, not a settled fact of the manuscript:**
  [Li Shangxin 2004](#lishangxin2004) reaches seven, reading one faded exemplar as a distinct form, and
  [Fang Zhensan 2005](#fangzhensan2005) eight (两类八种), with the only complete 64-row table; Fang also
  showed that the 58 slips are in two hands (13 + 45), so the symbol data come from two copies. *(Count
  attributed and the competing counts added 2026-09-05 — this sentence formerly gave Pu's six as if it
  were settled; see [CORRECTIONS.md](CORRECTIONS.md), 2026-09-05.)* In
  附錄二 (pp. 251–260) he argues the symbol class is **invariant under 綜 (reversal)** and gives a
  24 + 4 + 4 partition of the 64 into reversal pairs, complement pairs, and pairs that are both.
  **Two cessions and one limit, all of which bear on ROAE.** *(i)* The pair partition is not new to
  him and is not ours: it is the classical 非覆即變 / 二二相偶 doctrine (see [Kong Yingda](#kongyingda)),
  which he cites. **We claim no priority for the pairing insight.** *(ii)* He treats reversal and
  complement as two separate classification *labels* on pairs — his "both" category records the
  coincidence R(x) = C(x) for four pairs, **not** the composition R∘C. There is no four-element
  group, no action on a single hexagram, and no orbit language in pp. 251–260; his framing is
  philosophical (對立統一), not algebraic. *(iii)* **The published slip order is editorial, not
  evidence** — p. 135: 「又楚竹書《周易》尚不完整，**本篇卦序排列也暫按今本**」 ("since the Chu bamboo
  *Zhouyi* is incomplete, this volume's hexagram arrangement also provisionally follows the received
  text"). The manuscript therefore supplies **no independent second ordering**. Pu's proposed different
  sequence was rejected in print within months by [Li Shangxin 2004](#lishangxin2004) — the symbol classes
  sit inside the received 上/下篇, and Pu's own transitions follow the received order — and later by
  [He Zeheng 2009](#hezeheng2009); the survey of the field ([Chen Renren 2005](#chenrenren2005), p. 26)
  records Pu as the only proponent of a different order. *(Sentence added 2026-09-05.)*
  His invariance claim survives its first non-circular test — checked against only the symbols his
  per-slip 釋文考釋 reports as physically observed, excluding every entry 附錄二 reconstructs *from*
  the invariance: **3 testable pairs, 3 agreements, 0 disagreements** (corrected 2026-09-03 from "9 testable pairs, 9 agreements" — see [CORRECTIONS.md](CORRECTIONS.md); the verifier held nine *number* pairs but no symbol value, and only three pairs have **both** symbols in the transcribed record: (39,40) 蹇·解, (47,48) 困·井, (55,56) 豐·旅. The other six lie in slips 1–27, not yet transcribed). ⚠ *[CORRECTED 2026-11-10 — **4 testable pairs, 4 agreements, 0 disagreements**. A fourth pair, (43,44) 夬·姤, has both symbols in the per-slip record: Pu's 考釋 reports 夬's tail symbol on slip 39 (p. 189) — a symbol his 附錄二 table omits, as [Li Shangxin 2004](#lishangxin2004), p. 23, noted — and 姤's head and tail on slips 40 and 41. The hand-written pair list in `verify.py` left it out, so "only three pairs have **both** symbols" was wrong; (43,44) is not among the nine number pairs that list holds, so those nine still split 3 testable / 6 unobserved. The added pair agrees and sits inside one King Wen block, so the non-discrimination argument below is unchanged. Codex final review, F03-001#1; [CORRECTIONS.md](CORRECTIONS.md) CX-37B-B.]* The exclusion itself restates an objection
  [王振復](#wangzhenfu2004) raised in December 2004 — that Pu's same-symbol conclusion was reached by
  hypothesising the missing symbols — first known here through [Chen Renren 2005](#chenrenren2005), p. 25,
  and since read in Wang's own text ([Wang Zhenfu 2005](#wangzhenfu2005), §三, p. 15) *(credit added 2026-09-05; Codex final review, F03-001#7)*. That agreement is nonetheless
  **non-discriminating**, because King Wen seats every hexagram beside its own partner, so
  "respects reversal" and "constant on contiguous King Wen blocks" predict identically on every
  available observation. Reproduce with `python3 verify.py --check-kw-pair-adjacency` (reads no
  files). **This is a limit on what the evidence can show, not a criticism of his reading.**
  See [KING_WEN_PROVENANCE.md](KING_WEN_PROVENANCE.md). *(Added 2026-08-16 — volume obtained and
  read; the repo previously carried no citation to any excavated *Zhouyi* manuscript other than
  Mawangdui.)* [analyzed]

<a id="lishangxin2004"></a>
- **Li Shangxin 李尚信** (2004). "Chu zhushu «Zhouyi» zhong de teshu fuhao yu guaxu wenti" 楚竹书《周易》中的特殊
  符号与卦序问题 [The special symbols in the Chu bamboo *Zhouyi* and the question of the hexagram sequence].
  *Zhouyi yanjiu* 周易研究 2004(3) 总65: 21–27 (文章编号 1003-3882(2004)03-0021-07; 收稿 2004-05-17). Reprinted,
  retitled 楚竹书《周易》红黑符号与卦序问题, as ch. 3 of [Li 2008](#li2008) (so identified by Chen Renren 2013).
  **The original publication of the argument that the manuscript's symbols point to the received order** — thesis
  (§五): 「楚竹书卦序无疑是一个与今本卦序有关的卦序，而且极可能就是今本卦序」 — with five objections to [Pu's](#pu2003)
  different sequence (pp. 24–25: the classes cluster inside the received 上/下篇 rather than scattering; Pu must move
  his A-class to make the scheme work; his 阴阳变化 theory is implemented only by that move; the transition mechanics
  fail at 颐; Pu keeps using the received order — 「这不是偶然的巧合」). Three things cited by this project's
  manuscript-symbol notes, all from the page images. **(1) Delimiting is the floor, not the dispute** (p. 23):
  「这些符号不只是用来标示一卦卦文的开始和结束，如果仅仅为了这一目的，有没有必要运用这么多种复杂的符号，而最多只需要两种就
  够了」 — the marks' delimiting function is taken as given and the question is what the plurality of forms adds; the
  paper is therefore not a witness for a "punctuation versus structure" dichotomy, which no author in this literature
  holds. **(2) The form count is a classification choice.** He reaches **seven** forms against Pu's six by reading the
  颐 head (slip 24, from the enlarged photograph at Pu 2003 p. 36) as a small black ■ overlaid on a large red ■ and the
  颐 tail as the same form with the red fully faded; the seventh class rests on that one photo reading. His starting
  point is that 「一般朱色更易色褪」, so Pu's readings are systematically uncertain; the fading *observations* (蒙, 师, 艮
  tails) are Pu's own 考释 annotations, the fading-based *reclassifications* are his, and further instances are
  [謝向榮 2005](#xiexiangrong2005)'s. **(3) Slip 49 (艮 tail) read red by size** (p. 23): bare 匚 are written small, enclosing 匚 large; 艮's
  is large, 「故其中间当套有红色的「■」」 — a size regularity, not a pigment observation; his 图一 typesets the tail as
  enclosing-red without marking the fade. His own count from 图一: 14 hexagrams with head = tail (excluding faded
  cases), four differing 「如果将无妄亦算上」 — the reconstructed 艮 is inside the 14. Reads the symbols as a
  developmental-stage narrative over the received order under three assignment principles (reversal partners share a
  symbol; a self-reverse hexagram shares with its complement; the reversal pair's complement pair differs), and
  argues the 非覆即变 idea is already present in the Warring-States artifact (p. 23) — an argument on the same
  disputed evidence, not an attestation. Counts nothing. [read in full from 400 dpi page
  images; thesis re-verified against the extracted text]

<a id="jiangguanghui2004"></a>
- **Jiang Guanghui 姜廣輝** (2004). "Shangbo cang Chu zhushu «Zhouyi» zhong teshu fuhao de yiyi" 上博藏楚竹書《周易》
  中特殊符號的意義 [The meaning of the special symbols in the Shanghai Museum Chu bamboo *Zhouyi*]. 簡帛研究網,
  2004-05-16 (so cited by [Chen Renren 2005](#chenrenren2005); 05-17 in [Wu Yong 2013](#wuyong2013)); also *Zhongguo
  sixiangshi yanjiu tongxun* 中國思想史研究通訊 2 (June 2004): 15–17 (so cited by [He Zeheng 2009](#hezeheng2009),
  fn. 4). Read from a web repost of the 簡帛研究網 posting (simplified characters, unpaginated, one self-citation with
  stripped text); the print is not held, so no page numbers are given and every quotation below is "as reposted".
  **The published denial that the marks belong to the original text or encode its pairing, and the published form of
  the "constant on contiguous blocks" reading that [KING_WEN_PROVENANCE.md §6](KING_WEN_PROVENANCE.md) shows the
  symbol data cannot separate from reversal-invariance.** The marks are a diviner's look-up aid dividing the text
  into about seven 「卦区」 — 「就像今人在辞书中贴A、B、C、D一类标签一样」 — 「这些符号并不是《周易》原有的，而是筮者为了翻检
  方便加上去的」, and the editor 「将它们过多地联系到一起，可能把这些特殊符号的意义复杂化了」 with the 「二二相耦，非反即覆」
  pairing, whose formation he thinks 「可能更早」 than the marks (no evidence for the relative dating is given beyond
  the 汲冢 and 左傳 attestations of an early received-type text). His seven segments (乾–否, 同人–大畜, 頤–離; 咸–睽,
  蹇–井, 革–旅, 巽–未濟) are all unions of consecutive received pairs, so his model predicts every observed pair
  agreement without any invariance; he does not make the non-discrimination argument himself, and asserts instead
  that the marks 「并没有太大的关系」 to the pairing. Method, in his words a 「理论模型」: assume a complete copy at
  about 42 characters a slip and the received order (from the 汲冢 attestation), take the three 下經 segments whose
  heads and tails survive as 「标准段」, extrapolate the rest by 「大体均分和照顾特殊」; he grades his own weak segments
  (「证据颇嫌不足」, 「稍嫌不足」). **The 64-row reconstruction is therefore excluded here on the same rule as Pu's
  附錄二; only the attested segments and the conclusion are cited.** His exceptions fall exactly on the complement
  pairs (頤大過坎離 as 「两对对变卦」; 小過 marked with its neighbours' form 「因为《中孚》卦与《小过》卦是一对对变卦」),
  so the reading still presupposes recognition of those pairs. The text as held also carries an internal slip —
  大畜 as 「上经末卦」 and later 「《大畜》卦可能是下经的末卦」 — which Chen Renren 2005 (p. 24) transmits faithfully.
  [He Zeheng 2009](#hezeheng2009) p. 90 on the reading: 「今亦難爲論定」. The earliest of the 2004–05 readings, by
  posting date, on which the base function of the marks is ordinary. *(Added 2026-09-05; held second-hand via
  陳仁仁 2005 and 何澤恆 2009 until that date, and an earlier form of this entry carried 陳仁仁's wording 「爲了便於翻檢」
  where the text reads 「为了翻检方便」.)* [read in full from the repost; print not held]

<a id="wangzhenfu2005"></a><a id="wangzhenfu2004"></a>
- **Wang Zhenfu 王振復** (2005). "Shangbo guan cang Chu zhushu «Zhouyi» chuxi" 上博馆藏楚竹书《周易》初析 [the
  journal's English title: A tentative analysis on *Zhouyi* copied on the Chu bamboo slips collected by Shanghai
  Museum]. *Zhouyi yanjiu* 周易研究 2005(1) 總69: 10–16 (文章編號 1003-3882(2005)01-0010-07; 收稿 2004-11-10; 復旦
  大學中文系). The paper [Chen Renren 2005](#chenrenren2005) (p. 25) reports as remarks at the 山東大學出土文獻學術研討會
  of December 2004 — submitted a month before that meeting, printed February 2005; one work, cited here from its own
  text (until 2026-09-05 this entry rested on Chen's paraphrase alone, under the year 2004). §三 (pp. 14–16) is an
  early published critique of [Pu's](#pu2003) symbol argument ([Li Shangxin 2004](#lishangxin2004), printed earlier, objects to Pu's sequence; Codex final review, F03-001#5). **Three things it has priority over, in this
  project's own order of concession.** *(1)* **The reconstruction objection** (p. 15): to obtain the rule that
  「对立成组」 hexagrams share a symbol, Pu 「忽视师卦竹简之实际情况，将师卦之尾符也说成是红方形的」, and likewise reads
  the lost or undeterminable 蠱 tail (「本是残失无法判定」), 革 tail, 艮 tail and 小過 head as the same as that hexagram's other mark (「却被说成与其首符相同」) (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)
  (Pu 2003 pp. 30, 59, 61, 68); the conclusion therefore 「可以作进一步的讨论」. `verify.py`'s exclusion of every 附錄二
  reconstruction from the invariance test ([KING_WEN_PROVENANCE.md](KING_WEN_PROVENANCE.md) §6) restates this
  objection; it was written on 2026-08-16 before his text or Chen's report of it was read, and the priority is his.
  He does not use the words 假設 or 循環; "circular" is this project's label, not his. *(2)* **The 匚 count**
  (p. 15): the bare black bracket 「共出现过四次」 — 大畜 tail, 咸 head, 艮 tail, 旅 head (Pu 2003 pp. 35, 38, 61,
  65) — against 附錄二's 「只出现两次」: 「这不符合图版实际」; so it cannot be the divider between an upper and a lower
  part, and that division is itself 「整理、考释者的一个预设」 imported from the received 上下經 (pp. 15–16). His
  reading of the 艮 tail as bare, from the plates, is the earliest in the record (before [房振三 2005](#fangzhensan2005),
  [何澤恆 2009](#hezeheng2009) and [吳勇 2013](#wuyong2013)); this project's own measurement of that position
  (private record) finds no red and does not decide between his bare reading and the faded-red reading of Pu,
  [Li 2004](#lishangxin2004) and [Xie 2005](#xiexiangrong2005). The word 褪 does not occur in the paper: his count
  is a reading, stated without engaging the fading alternative, and rests on the two positions (艮 tail, 旅 head)
  that those authors read the other way. *(3)* The charge that 「对立与统一」 is a modernisation — 「总有一些学者自觉
  不自觉地将《周易》及其思想成就现代化、夸大化」; whether so mature a dialectic 「是否为楚竹书《周易》所本具，值得商榷」;
  matching head and tail marks 「并不能证明“对立与统一”的辩证法思想」. **What it does not contain:** any argument
  about what symbol evidence could in principle discriminate — the non-discrimination argument of
  KING_WEN_PROVENANCE §6 is not his, and the earlier form of this entry, which credited him with priority over "this
  project's impossibility argument", was too broad. His further limb (p. 16) — that 頤 stands between 大畜 and 咸
  with symbols matching neither, so no 匚-to-匚 adjacency exists — presupposes the received order at exactly the
  point Pu disputes (Pu moves 頤), and this project does not rely on it. Also gives his own 34-row head/tail table
  (p. 14), diverging from Pu at 師, 蠱, 革, 艮, 旅 and 小過; §一 (pp. 10–13, on the 一/八 numeral forms of the
  hexagram figures) is not summarised here. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) *(Entered 2026-09-05 from Chen's paraphrase;
  rewritten from the text the same day.)* [read in full from the CNKI text layer, in which 匚 prints as
  巨 and Arabic numerals are dropped; pp. 10, 14, 15 and 16 verified on the page image (the 文章編號 and 收稿 date are
  read from the image); pp. 11–13 text layer only; quotations follow the journal's simplified-character text]

<a id="xiejinliang2004"></a>
- **Xie Jinliang 謝金良** (2004; printed 2007). "Shangbo Chu zhushu «Zhouyi» yanjiu guankui" 上博楚竹書《周易》研究
  管窺 [A narrow view of research on the Shanghai Museum Chu bamboo *Zhouyi*]. Presented at the 山東大學出土文獻學術
  研討會 (December 2004); printed in 劉大鈞 主編,《簡帛考論》(上海: 上海古籍出版社, 2007年5月), pp. 154–165 — title,
  volume and pages from 謝向榮,〈楚簡《周易》論著目錄〉, *Zhouyi yanjiu* 周易研究 2008(6), item 109, read 2026-09-05;
  until that date this entry said the paper had no title or proceedings volume, which was false. **The chapter
  itself is NOT HELD (book-chapter loan requested); everything reported below still rests on
  [Chen Renren 2005](#chenrenren2005), p. 25.** As reported: he proposed several possible combinations of the symbols
  and the questions each raises, but had to concede that, the manuscript being incomplete, the surviving symbols
  「排列构不成有机的系统，即使似乎有规律可寻，但却很难知其然再知其所以然」 — form no organic system, and where a
  regularity seems visible its reason cannot be known. Named in HISTORY.md ([the publication-freeze entry](HISTORY.md#-2026-08-16-a-publication-freeze-and-the-claim-that-did-not-survive) and [the month's summary](HISTORY.md#2026-08-0808-30-the-month-the-project-spent-subtracting--a-cession-chain-a-publication-freeze-and-a-class-of-checks-that-report-clean-without-having-looked)) as
  having priority over this project's impossibility argument. The priority is his; the wording is 陳仁仁's; nothing
  here may be quoted as his own words. *(Added 2026-09-05 — the HISTORY.md entry that names him had, until this
  date, no entry here to point to; bibliographic data corrected the same day.)* [chapter NOT obtained; secondary via
  陳仁仁 2005 p. 25 only]

<a id="chenrenren2005"></a>
- **Chen Renren 陈仁仁** (2005). "Shanghai bowuguan cang Zhanguo Chu zhushu «Zhouyi» yanjiu zongshu" 上海博物馆藏
  战国楚竹书《周易》研究综述 [A survey of research on the Shanghai Museum Warring States Chu bamboo *Zhouyi*].
  *Zhouyi yanjiu* 周易研究 2005(2) 总70: 16–27 (文章编号 1003-3882(2005)02-0016-12; 收稿 2005-03-07; managing
  editor for the piece: [Li Shangxin](#li2008), one of the three sequence positions it adjudicates).
  The field survey to early 2005 (≈50 papers). **Records that the circularity objection to [Pu's](#pu2003) symbol
  argument was raised in December 2004, before any of this project's work, by two scholars — one of whose texts,
  [王振復 2005](#wangzhenfu2005), has since been obtained and is cited from its own pages; 謝金良's has not**:
  [王振复](#wangzhenfu2005) (at the 山东大学出土文献学术研讨会, 2004-12) — Pu's conclusion that paired
  hexagrams share head/tail symbols is reached 「通过对一些残失符号作出假设」, by hypothesising the missing symbols,
  and on his own identifications 匚 does not occur only twice, so it cannot prove a two-part division (p. 25); and
  [谢金良](#xiejinliang2004) (same conference) — the surviving symbols 「排列构不成有机的系统」 (p. 25). The
  survey's own verdict: 由于楚竹书《周易》的不完整以及符号的模糊，我们似乎很难确证其卦序，包括如何分篇的问题等，都只能作
  某种推测 (p. 25); of the three published reconstructions (Pu; 姜广辉; Li Shangxin) Pu's is the only different
  sequence and 「卦序问题总是一种推测」 (p. 26). Also reports 李尚信's three symbol-assignment principles (p. 24,
  from [Li 2004](#lishangxin2004)) and [姜广辉](#jiangguanghui2004)'s reading of the symbols as later
  finding-aids (p. 24). **Cited here as the source for 謝金良 2004 (not held) and, until 2026-09-05, for
  王振復**; the project's exclusion of the 附錄二 reconstructions from `verify.py`'s test restates 王振复's objection,
  credited to him through this paraphrase until his own text was obtained and, since 2026-09-05, from that text
  ([王振復 2005](#wangzhenfu2005), p. 15). Chen's paraphrase of him was faithful. *(Added 2026-09-05. Read privately
  2026-08-16 and 2026-08-20; named in HISTORY.md from 2026-08-29; not cited here until now.)* [read in full
  (visual); the four passages quoted here re-verified against the PDF's text layer; the
  谢金良 original NOT obtained; 王振复's obtained and read]

<a id="fangzhensan2005"></a>
- **Fang Zhensan 房振三** (2005). "Zhushu «Zhouyi» caise fuhao chutan" 竹书《周易》彩色符号初探 [A preliminary study
  of the coloured symbols of the bamboo *Zhouyi*]. *Zhouyi yanjiu* 周易研究 2005(4) 总72: 22–24 (文章编号
  1003-3882(2005)04-0022-03; 收稿 2005-05-20; managing editor 李尚信, whose seven-form count the paper rejects).
  Three pages that changed the evidential frame. **The 58 slips are in two hands** — 13 slips (第一类: 露锋行笔,
  结体宽散; slips 1, 5, 8, 20–27, 37, 49) and 45 (第二类: 藏锋行笔, 结体整饬), on stroke evidence and on doublets (利,
  涉, 不, 初 written differently on different slips) — so the manuscript is two copies and their symbol data
  「不能再糅合在一起分析」 (p. 24). That contradicts the same-hand attribution of [Pu 2001](#pu2001) as stated and is
  the basis of [He Zeheng 2009](#hezeheng2009) §五 and of Shaughnessy 2022 p. 444. **Eight forms** (两类八种, A–H:
  红块 · 黑块 · 黑半框 · 红块上置小黑块 · 黑半框内红块填实 · 红半框内置小黑块 · 黑半框内置小红块 · 红块上置小黑半框),
  lettered in order of first appearance 「为印刷和称引方便」, against Pu's six and Li's seven; and **a complete 64-row
  首符/尾符 table** (p. 23) with ★ for hexagrams lying at least partly on hand-1 slips and ※ for a damaged or missing
  symbol — the only complete, letter-coded, damage-flagged dataset in the literature (30 rows marked; his prose F-
  and G-tallies do not match the table, and two 第一类 are printed where 第二类 is meant — recorded privately). What he
  says the hands show: the form-classes are the same on both (「这些符号的形式虽与第[二]类符号相同，但其具体的形状却有
  别」); what differs is execution (hand-1 symbols 荒率, 信笔由之) and usage — in hand 1 「同卦异符是常见现象」, head/tail
  usage 并不严格, 无妄's first slip simply carries no symbol, and he 「颇疑」 the 蒙 and 师 tails never had one, against
  Pu's 朱色褪. Within the 45-slip copy he reads the classes as 卦名分组 markers, hedged 「似可」, clustering on runs of
  the received order (#5–8, #14–18, #32/33/38, #39–48, #49–56, #59/63) — the block reading this project's
  [KING_WEN_PROVENANCE.md §6](KING_WEN_PROVENANCE.md) argument already covers. His closing position: pre-Qin
  coloured-symbol practice was 不止一个系统, and every question tied to 今本卦序 「都有重新思考的必要，说详另文」.
  ⚠ **One reading of his table is this project's, not his**: that classes C and D occur only on ★ rows and F and H
  only on non-★ rows, and that every 同卦异符 case (Pu's 大畜, 咸, 颐; his 艮) lies in hand 1 while hand-2 hexagrams
  have head = tail 11 of 11 — a tabulation we made from his p. 23 and his 13-slip list, not a sentence he wrote.
  Cited for the hands, the eight forms and the table; his symbol evidence is the published volume, not autopsy of
  the slips. Counts nothing. *(Added 2026-09-05. Named in HISTORY.md from 2026-08-29 — where an earlier
  misreading of him is withdrawn — without an entry here until this date.)* [read in full; table
  transcribed twice independently, cell-identical; frame re-verified from the PDF's first
  page]

<a id="xiexiangrong2005"></a>
- **Xie Xiangrong 謝向榮** (2005). "Shilun Chu zhushu «Zhouyi» hong-hei fuhao dui guaxu yu xiangshu de tonghe
  yiyi" 試論楚竹書《周易》紅黑符號對卦序與象數的統合意義 [On the integrative significance of the red and black
  symbols of the Chu bamboo *Zhouyi* for the hexagram sequence and image-number theory]. *Zhouyi yanjiu*
  周易研究 2005(4) 總72: 10–21 (收稿 2005-05-06; the same issue as [Fang Zhensan 2005](#fangzhensan2005),
  pp. 22–24). References [1]–[10] on p. 21; [11]–[32] continue on p. 32 (「上接第21頁」), recovered separately.
  **The closest published work to this project's own symbol notes, and it pre-empts three things we had
  treated as ours.** *(1)* He asserts the Warring-States attestation of the pairing rule outright — 結語:
  「至少說明了"非覆即變"的思想，以及上下篇錯綜排序而各得十八卦形的原則，在戰國中後期已經形成」 — after
  [Li Shangxin 2004](#lishangxin2004) (p. 23) had said the same. This project declines that claim because the
  evidence cannot discriminate ([KING_WEN_PROVENANCE.md](KING_WEN_PROVENANCE.md)); it must also be said that the
  claim would not be ours if it could. *(2)* He has **both degenerate classes, all eight, correctly separated**
  (p. 17): 「四組具有互錯關係的不易卦（乾坤、頤大過、坎離、中孚小過）」 and 「四組同時互為相覆和相錯關係的特殊對應卦…
  泰否、隨蠱、漸歸妹、既濟未濟」 — the categories credited in his 按-notes to [濮茅左](#pu2003) — and treats the
  remaining 二十四組 (48 hexagrams) as the rest, observing that a hexagram's 相覆 partner and its 對卦 carry the
  same symbol. That is the quadruple structure described in words on the artefact; no group language, no
  orbit count. *(3)* **Colour fading as a systematic misreading hazard**: he argues that several published
  symbol readings are artefacts of faded red (紅塊色褪 at the 漸 head, 旅 head, 需 tail, 艮 tail, among
  others), endorsing and extending [Li Shangxin 2004](#lishangxin2004)'s argument — the fading reading and the
  seventh form are Li's (p. 13: 「他[李尚信]懷疑頤卦的首尾符應該是…紅色方塊已然色褪」), the further instances and
  reassignments are Xie's. This project's later instrumental measurement of the plates puts a number on an
  argument that was in print in 2005; the measurement is new, the argument is not. He also maps
  [Shao Yong](#shaoyong)'s 8 + 28 = 36 onto the received pair structure with 18 figures per canon, and
  quotes [Yu Yan](#yuyan)'s 上下經說 verbatim (p. 19). **What he cites, checked on audit:** [吳澄](#wucheng)
  twice (pp. 16, 18), both to 《易纂言外翼》 p. 5, the 〈卦統第一〉 純卦/合統 material; [崔述](#cuishu)'s 純/交
  definitions (p. 18); 邵雍, 俞琰, 朱元昇, 王夫之, 朱熹, 韓康伯. **〈卦對第二〉, 二十對, 正對 and 平對 appear
  nowhere in pp. 10–21**, so the cession of the orbit decomposition to 吳澄's 〈卦對第二〉 recorded in this file
  is not pre-empted by him. He classifies, tabulates and interprets; **he does not count arrangements** — no
  enumeration, bound, constraint system or orderings-of-the-64 statement anywhere. *(Added 2026-09-05. Read
  2026-08-16 and named in HISTORY.md from 2026-08-29; cited in this file only in passing until this date.)*
  [read in full, audited the same day with four claims of that read corrected; key passages
  (結語, the eight, the fading instances, the 俞琰 quotation) re-verified from the PDF's simplified-character
  text layer; journal p. 32 held via the following article]

<a id="kondo2005"></a>
- **Kondō Hiroyuki 近藤浩之** (2005). "Shanhai hakubutsukan zō Sengoku So chikusho *Shūeki* no
  «shufu» «bifu»" 上海博物館藏戰國楚竹書『周易』の「首符」「尾符」 [The "head symbols" and "tail
  symbols" of the Shanghai Museum Warring States Chu bamboo *Zhouyi*]. *Chūgoku tetsugaku* 中国哲学
  33 (Hokkaido University Chinese Philosophy Society): 1–20. ISSN 0287-1742. Chinese translation by
  Cao Feng 曹峰 in *Zhouyi yanjiu* 周易研究 2006(6); an open copy at jianbo.sdu.edu.cn carries two
  figures the journal printing omits.
  **The nearest published construction to ROAE's orbit framing, and the reason our negative is
  sourced rather than inferred from silence.** He collapses the 64 to **36 卦畫 by identifying 覆
  (= 綜, reversal) pairs**, then partitions those 36 into **nine 宮 of four**, deriving a 宮
  succession from the hexagrams whose head and tail symbols disagree. That is one step from an
  orbit quotient — but he **explicitly declines to take it**, leaving complement partners free to
  fall in different 宮: 「乾、坤等並不成對，分別屬於他宮之可能性也是存在的」. So the closest published
  work *of this kind* quotients by **綜 alone**, not by ⟨錯, 綜⟩.
  ⚠ **Do not read that as a general novelty claim.** A later sweep the same day found that the
  ⟨錯, 綜⟩ composite **is** constructed elsewhere in the Chinese literature — see
  [Li Shangxin 2002](#lishangxin2002), who names the joint object 「六十四卦錯綜圖」 and the
  relation 「互為錯綜卦」 (stated for the eight trigrams, with no orbit partition of the hexagrams — see that entry; Codex final review, AIF-001#2). Kondō's significance is narrower and specific: he is the
  scholar who came closest to an orbit quotient **of the manuscript symbols** and consciously
  declined it.
  **On the base function of the marks (added 2026-09-05).** §五 reads both marks as ordinary scribal punctuation
  with a colour code laid over it: 「首先不應該忘了這兩處符號是所謂的墨釘符號」; the head mark's purpose 「是爲了區別卦辭和
  卦名」; the tail mark 「起到墨釘的最一般的作用，表示段落的終結」, and in the 周易 additionally 「依據二色三層構造的圖案，來
  表示那個卦所屬之宮」. 墨釘 is the series' own category ([上博（一）凡例 七](#ma2001)). His classification (【A】–【H】)
  is made 「僅限於可以確認的符號」 from the 彩色圖版, independently of Pu's table, and reads the slip-48 艮 head and the
  slip-49 tail both as 【Ｈ】(内紅、中空、外黑). This is an early held statement in print that the base function is
  ordinary ([Li Shangxin 2004](#lishangxin2004), p. 23, already takes the delimiting function as given, and [Jiang Guanghui 2004](#jiangguanghui2004) is earlier by posting date; Codex final review, F03-001#6). Consequence for this
  project: "ordinary punctuation" and "dedicated apparatus" are not rival readings in this literature — they are floor
  and superstructure — and any statement here that the marks are a structural apparatus must say so.
  *(Added 2026-08-16. Corrections welcome: this is a statement about our literature search, not a
  novelty guarantee.)* [analyzed via the Chinese translation; read in full via the Chinese
  translation; Japanese original not obtained]

<a id="sun-li2008"></a>
- **Sun Weilong 孫偉龍 and Li Shoukui 李守奎** (2008). "Shangbo jian biaoshi fuhao wu ti" 上博簡標識符號五題 [Five
  questions on the marking symbols of the Shanghai Museum slips]. 簡帛網 (武漢大學簡帛研究中心), posted 2008-10-14
  (received 2008-10-10; 定稿 2007-11-01), `http://www.bsm.org.cn/?chujian/5088.html`. Grew out of the authors'
  《上海博物館藏戰國楚竹書（1–5）文字編》 symbol inventory (國家社科基金 04BYY014).
  **The corpus-wide caution that fixes how much a text-specific apparatus can prove.** Surveying the symbols of all
  35 texts of vols 1–6 (their division; the editors' count would be 38, three editor-split pairs being merged), they
  conclude: 「各篇標識符號的使用差別很大，雖有一定的「規律」，但這些「規律」僅限於同一種筆跡書寫的篇章內，在楚簡範圍內並不
  具備規律的普適性。同一功能的標識符號，在不同篇目中用形體不同的符號來表示…同一種符號在不同的篇章中又可以表示不同的
  內容」 — symbol conventions hold within one hand and vary between texts as the rule. For this project that is the
  published reason a 周易-specific apparatus is the expected case, and so is consistent with a structural function
  and equally with a scribe's own convention; uniqueness within the corpus does not discriminate. Ten functional
  categories (卦畫 and 卦首尾標識符號 among them — 周易-only by construction, since the 周易 is the only 卦 text in
  vols 1–6, so not independent confirmation of anything); 篇尾符 present in 23 (fn. 17: 22) of 35 texts and 章節符 in
  10 of 35 — counts by presence, shape and position, with **no colour dimension**, so a control for shape and
  frequency only and none for red/black. The one hexagram-mark passage (§五.3): the slip-48 艮 head mark is
  「黑框內填朱」 (red interior — the source of the reading is unstated) and, because 艮 must be read twice (「艮。艮其背」),
  「爲卦首符號兼表重文」 — a head mark doing ditto duty; the earliest such reading we can find, flagged by them as one
  example (「因例證不多…尚可進一步討論」). Also: the ditto mark under 貞 on slip 53 is judged a scribal error, and the
  咎 on slip 54 a supplied graph without a supplement mark. The preserved copy has lost every glyph image, so no
  shape claim can be taken from it. Counts nothing about orderings. [read in full
  from the preserved HTML; glyph images lost]

<a id="hezeheng2009"></a>
- **He Zeheng 何澤恆** [journal romanisation Ho Chak-Hang] (2009). "Lun Shangbo Chu zhushu «Zhouyi» de yixue fuhao
  yu guaxu — Pu zhu «Chu zhushu ‹Zhouyi› yanjiu» duhou" 論上博楚竹書《周易》的易學符號與卦序——濮著《楚竹書〈周易〉研究》讀後
  [A discussion of the order of the hexagrams and symbols of the Shanghai Museum Chu bamboo manuscript of the
  *Book of Changes* — a reflection on Pu Maozuo's *Research on the Chu Bamboo Manuscript of the Book of Changes*].
  *Taida Zhongwen xuebao* 臺大中文學報 30 (June 2009): 69–94. Presented Nov 2007; received 2009-02-15.
  **The principal published critique of [Pu's](#pu2003) alternative sequence, the nearest published predecessor of
  this project's non-discrimination argument, and the source of the "private convention" reading of the marks.**
  On the marks' nature (p. 90): 「這些符號是否如姜廣輝先生所推想，乃劃分「卦區」，以方便識別和翻查，今亦難爲論定。竊疑此等
  符號殆出私訂，並非一般通行應用的符號」 — a copyist's private convention, not a current system; for this project, the
  second published reason (with [Sun and Li 2008](#sun-li2008)) that a 周易-specific apparatus is what a scribe's own
  convention looks like. Reads the slips 「逐卦將釋文與原影彩印圖版對讀」 (p. 75); accepts [Fang 2005](#fangzhensan2005)'s
  two hands (p. 85, fn. 31, citing p. 22), subdivides the 13 slips into seven groups (pp. 86–87) while doubting the
  "two 抄本" framing (鄙意以爲尚可商榷, p. 86), and finds that seven of his nine symbol anomalies fall on those 13
  slips (「這不是有點巧合嗎？」, p. 89). On 艮: p. 83 — the head is 〔黑方紅丁〕 and the tail 〔黑方〕, 「若不硬是認定它是本來
  內有紅丁而褪了色，也就不知如何爲說了」; p. 88 — slip 48 belongs to the 45-slip hand while slip 49 「字體懸殊，無疑別出一手」;
  p. 89 — 《艮》尾符（簡四十九）：〔黑方〕, 「卻未見紅丁」. fn. 25 (p. 80): Pu's 「朱色褪」 readings of the 蒙 and 師 tails
  are, on the plates, 缺寫未見, the same situation as 無妄's absent head, 「不應作兩種不同標準的鑑別」. On the sequence
  (§三, pp. 78–81; §七, p. 92): Pu's different-sequence claim needs three assumptions — 非覆即變 pairing, 陰陽轉化
  semantics, 諸簡一體 (one hand, one convention) — and the first 「實即源於今本之序，決不足以論定別有卦序」; only 需訟 and
  謙豫 have all four head/tail symbols verifiable on the plates (p. 80), a stricter criterion than this project's;
  treating the anomalies as copyist error, the 丁-forms fall in the received 上經 and the nested forms in the 下經
  (咸–睽 8, 蹇–井 10, 革–未濟 16; p. 90), so 「簡本的卦序與今本相同的可能性恐怕還大一些」; conclusion 尚難推定先秦《周易》另有
  與今本不同的卦序. Shaughnessy (2022, p. 444) calls it the most reasonable published analysis. **Distinct from, and
  earlier than, [KING_WEN_PROVENANCE.md §6](KING_WEN_PROVENANCE.md):** He argues the pairing premise cannot yield a
  sequence; this project adds that the observed symbol agreement cannot separate reversal-invariance from
  block-constancy. Credited as the prior statement of the circularity, not of the block/reversal point. *(Added
  2026-09-05; on our shelf, unread into the public record, when §6 shipped on 2026-08-16.)* [read in full from page
  images; symbol passages pp. 73–93 re-read; the held PDF's text layer is empty]

<a id="wuyong2013"></a>
- **Wu Yong 吳勇** (2013). "Lun Chu zhushu «Zhouyi» zhi teshu fuhao" 论楚竹书《周易》之特殊符号 [On the special
  symbols of the Chu bamboo *Zhouyi*]. *Huazhong xueshu* 华中学术 8: 63–72.
  **A fourth reading of the marks' function, and a denial that they are special at all:** 「本文进一步认为，这些符号
  并不特殊，其实就是分卷符号」 — volume-division marks, after Pu's 阴阳消长, [Li's](#lishangxin2004) 阴阳和合 and
  [Jiang's](#jiangguanghui2004) finding-aids; for this project one more reading on which the base function is
  ordinary. On 艮: accepts the head as 匚套以红■ (with 恒, 遁, 睽) and doubts Pu's tail — 「濮先生说艮卦「尾符为黑匚套以红■
  （中红褪）」，实际中红完全看不出来，可能其实艮卦尾符就是黑匚吧」 — from the plates, overriding Pu on the same evidence.
  Two further things cited here. (i) A third observational count: of the 30 hexagrams with any surviving symbol only
  **19** have both head and tail intact, 「仅占四分之一多点」 of the 64 (p. 64). (ii) **An explicit statement of the
  circularity**, applied to himself and to both predecessors: 「我以上的推测，仍然不得不建立在今本卦序的基础上…前提必须是楚
  竹书《周易》确实是按照今本卦序来排列的，否则一切推测都不能成立」, noting that Pu's different-sequence reconstruction
  「往往又不自觉地建立在今本卦序的基础上」 (p. 71). Cites 濮 2006, Li 2008 and 姜广辉 2004. Counts nothing. **Not read in
  full:** the head, the §一 symbol table and its 说明, the 匚 and 艮 passages, the function argument and the
  conclusion were read from the extracted text (about half the paper); the rest was not.
  [read in part from the extracted text — head, symbol table, 匚/艮/function passages,
  conclusion; NOT read end to end]

<a id="lishangxin2000"></a>
- **Li Shangxin 李尚信** (2000). "«Xugua» guaxu zhong de yinyang pingheng hubu yu biantong pei sishi sixiang" 〈《序卦》卦序中的陰陽平衡互補與變通配四時思想〉. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) *Zhouyi yanjiu* 周易研究 2000(3) 总45期: 51–60 **+ p.73**. Read in full 2026-08-20 (`FABLE_LI_SHANGXIN_2000_AUDIT_20260820.md`, roae-private — a private reading-audit note, not publicly accessible; the bibliographic facts stated here are checkable against the published article itself). Completes his 1999→2002 arc. ⚠ The 文章编号 suffix `-0051-10` counts only ten pages, so **p.73 — which carries the tail of the appended Q&A and the entire five-item reference list — is easily missed**. His arithmetic (the 当位 parity rule with exactly two exceptions, the A/B 28–20 yang mirror, the 13/25 tripartition) was independently recomputed and holds. **Added 2026-10-08 (from the 2026-08-20 audit):** p. 53 states the S25–28 configuration this project measures as `ccn4` — A区 (卦位 25–28) 外卦皆为兑卦, 内卦依次为乾、坤、坎、离 四正卦 — crediting the core observation to 顾伯叙《〈序卦〉研究》(1997, in 象数易学研究（二）; not held), eleven to fourteen years before [Schulz 2011/2016](#schulz2011); his 当位说 (类阳 pair-columns at odd 卦位, 类阴 at even, 三阴三阳 neutral, exceptions 夬姤/萃升 at columns 25–26) is the station-parity rule this file credits to Schulz 1990, stated independently. The ×5×10⁷ population measurement and the SAT decision remain this project's.
<a id="lishangxin2002"></a>
- **Li Shangxin 李尚信** (2002). "«Xugua» guaxu zhong de «canwu» «cuozong» sixiang"
  〈《序卦》卦序中的「參伍」「錯綜」思想〉 [The "canwu" and "cuozong" conceptions in the *Xugua*
  hexagram order]. *Zhouyi yanjiu* 周易研究 2002(6) [no. 56]: 46–49, 61.
  **Read in full from the original PDF, 2026-08-16.** An intermediate summary of this paper
  overstated it in one direction and a first correction overstated it in the other; what follows is
  from the source.
  He composes 錯 and 綜 **informally** and names the resulting relation 「**互為錯綜卦**」 — but the
  passage doing so is about the **eight trigrams**, explaining the 《易緯·乾坤鑿度》 「古文八卦」
  ordering: 「乾之錯為坤，坤之綜仍為坤，故乾坤互為錯綜卦；巽之錯為震，震之綜為艮，故巽艮互為錯綜卦。
  他卦倣此，坎離、震兌亦分別互為錯綜卦。」 At the hexagram level the composite appears once:
  「屯蒙變鼎革為錯，變革鼎則為錯而綜」. His operations are attributed by him to 來知德 and 孔穎達
  (「明來知德即把『錯』理解為孔氏所說的『變』…他還把『綜』理解為孔氏所說的『覆』」), and the
  「六十四卦錯綜圖」 he invokes is the **classical 36-figure woodcut he reproduces**, not a
  construction of his.
  He **is** conscious of the degenerate cases: 「泰否與隨蠱（泰否與隨蠱的錯卦皆為其本身，它們有相同的
  性質，故它們算一對）」, with 頤大過、坎離 excluded as 「皆為特殊卦，不算在內」 — but as ad-hoc
  exclusions inside a numerological scheme, not as an orbit-size classification.
  **What it does NOT do, verified by full read:** it forms **no orbit partition of the 64** (his
  錯綜卦 are a *selected subset* — five per canon, chosen because their spacings realise 3 and 5),
  uses **no group language** (no 群, no closure, identity or inverse), and **expressly declines to
  constrain the arrangement space**: 「關於錯綜卦的具體選取問題，即各個卦位究竟應排何卦的問題…此處
  暫不予討論。」 The paper's purpose is 象數 exegesis — reading 參伍 in the 《繫辭傳》 as 三才/五行,
  and the sequence as built to realise 3-spacings and 5-counts.
  **Consequence for scoping, stated carefully in both directions.** This project claims no priority
  for composing the two operations or for noticing 錯 = 綜 on the degenerate pairs — the composition is
  [朱元昇](#zhuyuansheng)'s, complete by 1270, and 來知德 names the degenerate cases without composing (see those entries; Codex final review, F03-007#3). **But citing this paper as prior *orbit* work would overstate it**, and
  our ordering-level claim ([TR5](../reports/TR5_SYMMETRY.md)) is **not** narrowed by it, since he
  defers even which hexagram occupies which position. Hexagram-level orbit structure remains ceded —
  classically to [朱元昇](#zhuyuansheng), in modern form to [Zhang Qingyu 1998](#zhang1994) and [Radisic 2026](#radisic2026).
  ⚠ *Two textual cautions for anyone quoting this article.* Journal page 61 is **shared**: its upper
  half (the 卦氣說 material and a reference list ending 責任編輯:劉玉建) belongs to a **different
  article**; Li's text resumes under 「(上接第49頁)」. And the typeset 綜 definition ends 「即為錯」
  where 「即為綜」 is plainly intended (屯→蒙 is a reversal) — an apparent printing error.
  Related items in the same programme. 〈今本《周易》六十四卦卦序的基本骨架〉 *Zhouyi yanjiu*
  1999(4) and 〈《序卦》卦序中的陰陽平衡互補與變通配四時思想〉 2000(3) were (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) **obtained and read
  2026-08-16** (both free from CNKI); *(status corrected 2026-08-19 — this line previously read
  "texts not yet obtained", which was true when written and is no longer)*. ⚠ **The 1999(4) read is a
  single, unaudited pass and nothing is cited from it here**; the 2000(3) article was later read in full and audited and is cited as [Li Shangxin 2000](#lishangxin2000). PhD 《今、帛、竹書〈周易〉卦序研究》
  (Shandong Univ., 2007): later obtained and read first-hand — see [Li 2007](#li2007) (Codex final review, F03-001#8).
  *(Added 2026-08-16 — found by a targeted sweep of the excavated-manuscript symbol literature,
  which the 2026-07-30 prior-art review did not cover. That review was scoped to 卦序 mathematics;
  this paper sits in neither field cleanly and was missed by both.)* [analyzed; free PDF
  from the Shandong University 易學 centre]

<a id="li2007"></a>
- **Li Shangxin 李尚信** (2007). *Jin, bo, zhushu «Zhouyi» guaxu yanjiu* 今、帛、竹书《周易》卦序研究
  [Doctoral dissertation, Shandong University]. **Read first-hand 2026-08-24, with all six
  construction principles extracted verbatim 2026-08-27.** The direct ancestor of the 2008 book
  ([#li2008](#li2008)): his 后记 says the thesis collects his prior 卦序 publications with
  revisions. Six construction principles (建构原则, after [Shen Youding](#shen1936)) for the
  received order, as enumerated in his chapter structure — 非覆即变 (= the classical C1 pairing),
  a host-hexagram skeleton (主卦统领从卦), a yin-yang balance/complementation rule
  (阴阳平衡与变通互补), 变通配四时, "参伍""错综" numeric spacing, and nuclear-hexagram clustering
  (互卦用中 — renamed within the 2007 revision itself from 方以类聚, per his 后记) — his own lists
  being explicitly open-ended (主要有…等). Asserts that the sequence's meaning-system together
  with its arranging principles fixed each hexagram's position
  (正是这套意义系统与排卦原则确定了今本卦序各卦的排列位置), hedged elsewhere to "most" hexagrams;
  the determination claim is thus **joint** (象数义理合一) — not a claim that a formal constraint
  set alone determines the sequence. Performs local elimination derivations but presents no
  end-to-end derivation (declared too cumbersome); the thesis itself exhibits a tie its principles
  cannot break, resolved by an appeal outside them, and leaves within-pair orientation expressly
  unsolved for at least four pairs (这个问题我们还没有找到满意的答案). In his 2019 reply to
  [Sun Li](#suli2019) he attaches a question mark to his own earlier determination claim
  (「似乎就有必要打上一个问号了」). **Counts nothing — no cardinality, bound, or estimate of any
  solution space appears.** See the attribution note at
  [#uniqueness-conjecture](#uniqueness-conjecture). [analyzed first-hand; principles
  extracted verbatim and adjudicated]
<a id="chenrenren2013"></a>
- **Chen Renren 陈仁仁** (2013). "Li Shangxin guaxu yu jiegua yanjiu de chengjiu yu buzu" 李尚信
  卦序与解卦研究的成就与不足 [On Prof. Li Shangxin's accomplishments and problems in his research on
  the order and interpretations of the hexagrams]. *Zhouyi yanjiu* 周易研究 2013(4) 总120: 59–74
  (文章编号 1003-3882(2013)04-0059-16).
  A sympathetic peer review of [Li Shangxin (2008)](#li2008), opening with 李学勤's judgement that
  the two best derivations of the received order are 沈有鼎's and Li's. **Granting all six of Li's
  principles, Chen finds every 36-unit position fixed but the within-pair order of eleven pairs
  undetermined** — 需讼·师比·小畜履·同人大有·谦豫·随蛊·晋明夷·家人睽·蹇解·渐归妹·丰旅 — 「无法确定耦卦内部
  的先后之序」, and calls for further work on that 微观卦序. This is an independent, contemporaneous
  confirmation of the hedge recorded at [#li2007](#li2007) and in the [uniqueness-conjecture
  note](#uniqueness-conjecture): the system leaves orientations open (Chen's residual is larger
  than the "at least four pairs" the thesis itself concedes). Chen also objects on principle to
  deriving positions 49 (革) and 60 (节) from hexagram *names* via the Ten Wings: 「卦序应该在卦名之先，
  应该不依卦名之义，纯依卦形的特点就可以排定卦序」 — the sequence should be derivable from hexagram
  form alone, prior to and independent of the names — **a stated form-only principle in the 象数
  literature, 2013, which is the methodological stance this project takes** (constraints on form,
  never on names) and is credited here as prior. Notes that Li 2008 ch. 3 is the 2004 paper on the
  Chu-manuscript symbols ([#lishangxin2004](#lishangxin2004)). Counts nothing; asserts no
  constraint-determinism; precedes Li's 2019 question mark by six years (whether it prompted it is
  not known). [read in full from the extracted text; the CNKI text layer drops Arabic numerals; the count is printed —
  「共11对22个自然卦」 (p. 67; also p. 61) — page-verified; frame verified from the PDF's first page]
<a id="suenaga2012"></a>
- **Suenaga Takayasu 末永高康** (2012). "Kinbon *Shūeki* no kajo o megutte" 今本『周易』の卦序をめぐって
  [On the hexagram order of the received *Zhouyi*]. *Tōyō koten-gaku kenkyū* 東洋古典學研究 34: 1–18.
  Independent rediscovery of the (Z/2)⁶/XOR framing (yin=0/yang=1, six-bit vectors), the order-8
  subgroup of the 8 self-reverse hexagrams, and the coset organization of reversal-pairs — and
  **an independent arrival at counting the arrangement space**: computes exactly
  1395 = [6 choose 3]₂ order-8 subgroups, and poses (but does not complete — halted, he reports, by
  his calculator's display) the product 1395 × 56 × 48 × 40 × 32 × 24 × 16 × 8 ≈ 1.47×10¹³ for
  eight-palace-style templates. ⚠ **[FIRSTNESS CLAIM WITHDRAWN 2026-08-28 — this read "the first author we have located to start counting the arrangement space". This project's own Chen Zhuangwei adjudication ruled that FALSE AS WRITTEN on 2026-08-24; the sentence entered main on 2026-07-31 (`6a3feaaa`) and was never removed. Q-127 (DONE) and Q-263 (OPEN) both recorded it as no longer live because the checks read this section's preamble (:525) and never this entry body — so Q-263's question to the operator rests on a false premise. No firstness is asserted here; the cession chain is public. Found by the D2 novelty lens; see Q-358.]** He also reports finding **no rule that fixes the King Wen sequence**
  (an informal under-determination statement). His counted objects (F₂⁶ subspaces; algebraic
  templates) are disjoint from ROAE's constraint-satisfying total orders; he never completed or
  validated a count; he conjectures that the received order was produced by shuffling his coset grouping under some rule (p. 9) but reports finding no such rule (p. 10), and his trial shuffles (附録4, pp. 15–17) do not reproduce it. Simple closed-form counts
  of constrained hexagram-arrangement spaces appear earlier in the Chinese literature —
  [Huang Shisheng (1997)](#huangshisheng1997), transmitting a count he attributes to
  沈宜甲/董光璧, and [Chen Zhuangwei (2007)](#chenzhuangwei2007) — see those entries; Suenaga's
  algebraic counting (subgroup enumeration, template products) is of a different kind. We have found no other hexagram-sequence
  work by him (his published field is *Liji* studies); on the evidence we have, the paper reads as
  the terminus of the Ouyang (1992) → Suenaga (2012) lineage rather than an isolated spike. [analyzed; obtained via Hiroshima OA]
<a id="luojianjin2015"></a>
- **Luo Jianjin 罗见今** (2015). "Zhouyi guaxu de duicheng jiegou tanze" 周易卦序的对称结构探赜——
  邵雍先天图的数学解析和应用 [Exploring the symmetric structure of the Zhouyi hexagram sequence: a
  mathematical analysis and application of Shao Yong's Xiantian diagram]. *Gaodeng shuxue yanjiu*
  高等数学研究 [Studies in College Mathematics] 18(4): 33–39.
  [doi:10.3969/j.issn.1008-1399.2015.04.013](https://doi.org/10.3969/j.issn.1008-1399.2015.04.013).
  *(Title confirmed 2026-07-31 from the article PDF; an earlier acquisition-tracker variant was a
  back-translation of the English title.)* A mathematics-
  journal symmetry analysis of the King Wen (plus Guicang and silk-text) orderings — binary hexagram
  values, the Shao Yong rhombus, three involutions (his coinage 交射), and a five-class pair-symmetry
  classification of the received sequence. **Poses the enumeration question this suite answers** —
  §5.1 asks, as a derived open mathematical problem (还可引出一数学问题): "under the condition that
  the Zhouyi's structure is unchanged, how many orderings can the 64 hexagrams generate? It should
  be far smaller than the usually assumed 64!" (在周易结构不变的条件下，64卦可衍生出多少种排序方式？
  应比通常认为的 64！要小得多) — without formalizing constraints, computing any count, bounding the
  space, or introducing a group on orderings. To our knowledge the question remained unanswered in
  the literature; ROAE's exact counts and estimates (TR-4, TR-11) are, we believe, the first
  quantitative answers to Luo's 2015 question. [analyzed]

### Additional works reviewed for priority

*(Added 2026-07-31.) The priority survey covered the broader Chinese-language mathematical literature
on the hexagram sequence. The works below were reviewed and are listed for completeness: **none states
the constraint-satisfaction enumeration problem, computes a constraint-satisfying ordering count,
proves a limitative/ceiling result, or gives a machine-checked formalization** — each is descriptive,
constructive, or confirmatory in aim, and so is not prior art for this project's specific
contributions (the exact C1∩C2∩C4 and C1∩C2∩C4∩C5 full-scale counts — C1–C5/C1–C7 remain validated estimates — the equivariance ceiling, and the Lean formalization).
Recorded here to document the survey's breadth.*

<a id="guchengcheng2021"></a>
- **Gu Chengcheng 谷成城** (2021/2022). *Xitong kexue xuebao* 系统科学学报 30(3). An intension-lattice /
  systems-theory reading; the author notes that lattice methods yield a *sufficient-not-necessary*
  condition and cannot derive the King Wen order de novo (confirmatory, not enumerative).
<a id="liugang2017"></a>
- **Liu Gang 刘钢** (2017). "Lun xiantian yitu yu buer daishu de dengjiaxing" 论先天易图与布尔代数的等价性——从格论的观点看. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)
  *Zhexue dongtai* 哲学动态 2017(11): 88–92. Proves the Fuxi (先天) eight-trigram diagram is isomorphic
  to the Boolean algebra 2³ — a structure characterization of the *trigram* diagram, not the sequence.
<a id="houweimin1997"></a>
- **Hou Weimin 侯维民** (1997). "Fuxi guatu zhong de buer daishu" 伏羲卦图中的布尔代数. *Zhouyi yanjiu*
  周易研究 1997(3): 81–85. A Boolean-algebra reading of the Fuxi diagram (八卦 as B₂³, 64 as B₂⁶); descriptive.
<a id="kezineng2001"></a>
- **Ke Zineng 柯资能** (2001). *Zhouyi yanjiu* 周易研究 2001(3): 79–91. The Fuxi (先天) order as a binary
  ordinal (Peano-style) system; concerns 先天, not King Wen.
<a id="wangjunlong2002"></a>
- **Wang Junlong 王俊龙** (2002–2005 trilogy; 2007; 2010; 2014). The 2002–2005 trilogy fits closed-form
  index formulas (Fibonacci, geometric, periodic) to the positions of hexagram classes in the fixed
  received order, and in 2003 applies the inclusion–exclusion principle (容斥原理) to tally hexagrams
  by trigram content within it — counting hexagrams, never orderings. 2010 concerns symmetric-ternary
  and complex encodings of the eight trigrams and does not treat the 64-sequence. 2014 proposes a
  generative 卦變 procedure (「大衍程序」 plus a 相錯 supplement) that reproduces 60 of the 64
  positions (52 by the main procedure, 8 by the supplement) and reports that 隨/蠱/漸/歸妹 cannot be derived by either. He states
  the result positively (「一个能够解释今本《周易》卦序结构的演卦程序是存在的，尽管该程序需要补充程序加以完善」); his 「事实上不存在这样的演卦程序」 denies only
  李尚信's proposed derivation of all 64 from the A区 block. The four-hexagram residue, which he reports himself, is a constructive-direction partial negative in the same family as [孫利 2019](#suli2019) and 李尚信's 2019 reply in the same
  issue (see [Li Shangxin](#li2007)). (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) *(All six items read in full — 2002 and 2010
  completed from page images on 2026-09-04, their earlier "full" reads having covered only the
  text-layer pages; the 2002–2005 trilogy adjudicated against full texts 2026-08-27; verdict
  unchanged, none counts orderings. The 2007 chapter — 〈极深研几数成序 致远索隐解是图——今本《周易》
  序卦、杂卦分布规律坐标几何通解〉, in 刘大钧 主编《大易集释》, 上海古籍出版社 2007, 下册 pp. 812–836
  (proceedings of the 2005 青岛 易学与儒学国际学术研讨会) — was read in full from an interlibrary-loan
  scan on 2026-10-10. It numbers the 36 reversal-classes 1–36 in the 序卦 order and again in the 杂卦
  order (the three unpaired 杂卦 tail hexagrams as x, y, z), places the integers 1–36 on a fixed
  6×6 lattice (his 「河洛七七方阵图」: 7×7 = 49 lattice points with one row and one column left empty,
  odd numbers to one side of a 「界河」), and reads each line-count class's points as lines, triangles
  and prisms; the index formulas are the trilogy's (36 − 2ᵏ, 19 − 2ᵏ, 3(7+k)), now applied to the
  杂卦 as the 2005 paper had promised. Both orders are inputs; nothing is counted over orderings (the
  largest cardinal named is 55); the station-parity observation it builds on is credited by the author
  to [Li Shangxin 2000](#lishangxin2000); and he calls the work 「一次初步尝试」 whose method 「尚有待
  进一步研究」. Its class numbers, lattice rules and stated lines were recomputed by machine from
  `verify.py`'s hexagram table (a reading check, not a published result); the lattice's column order
  is the one of 720 under which both of his 序卦 three-point lines are collinear, which is why we read
  it as a description fitted to the two orders rather than a derivation of either. Verdict for all
  six 王俊龙 items unchanged: counting hexagrams and fitting their positions, never counting
  orderings.)*
<a id="wuguokai2012"></a>
- **Wu Guokai 吴国凯** (2012). *Yangming xuekan* 阳明学刊 6: 193–226. A formula fitting the Jing Fang
  eight-palace (京房八宫) order, within Ouyang (1992)'s coset framing.
<a id="zhangkebin2020"></a>
- **Zhang Kebin 张克宾** (2020). "«Zhouyi» guaxu er ti" 《周易》卦序二题. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) *Zhongguo zhexue shi* 中国哲学史 2020(2): 49–55.
  An exegetical treatment that itself notes the ordering's non-uniqueness.
<a id="zhaozhongguo2008"></a>
- **Zhao Zhongguo 赵中国** (2008). *Zhouyi yanjiu* 周易研究 2008(1): 75–82. A historiographical survey of
  the 先天-diagram / binary-encoding debate.
<a id="suzhi2017"></a>
- **Su Zhi 苏智** (2017). *Weinan shifan xueyuan xuebao* 渭南师范学院学报 32(15): 45–50. A
  Saussurean-semiotics reading (non-mathematical).

⚠ **[CORRECTED 2026-09-01 — the nine entries immediately above carried no HTML anchor, against the
promise at the top of this file that every bibliographic entry has one. Each gives author, year, journal,
volume and pages in this file's own entry form, and this section exists to record what is ceded to each,
so they are entries rather than passing mentions. Anchors added following the stated convention. A
full-file parse initially flagged eighteen entry-shaped lines as unanchored; reading them cleared nine —
the short-list restatements near the top of the file whose full entries carry anchors elsewhere
(`wilhelm-baynes1967`, `cook2006`, `mckenna-mckenna1975`, `shaughnessy1996`, `shaughnessy2022`,
`chan2026`, each verified present), plus three cross-references that are not entries. These nine were the
real ones, and none of the nine surnames had an anchor anywhere in the file before this edit.]**

<a id="acquisition-2026-08"></a>
### The 2026-08 prior-art acquisition round — annotated (added 2026-08-29)

*In August 2026 this project obtained and read, in full, every obtainable hexagram-sequence paper
by the authors below (most from CNKI), specifically to close the gap between what had been read
and what was cited: of the authors read that month, ten were previously cited nowhere in this
file. Factual annotations were drafted from the full texts; every prior-art verdict was rendered
in a separate adjudication pass (2026-08-27) against the full extracted texts, with all orbit and
class arithmetic re-derived against `verify.py`'s own bit operations. Each entry states what the
work contains, how it intersects this project, and what — if anything — is ceded to it. Residual
unobtained items: 王俊龍 2007 (in 劉大鈞 ed. 大易集釋, pp. 812–836; obtained by interlibrary loan and read in full 2026-10-10 — see [#wangjunlong2002](#wangjunlong2002));
欧阳维诚 1993 《周易的数学原理》 (obtained by purchase and read in full 2026-10-08; see
[#ouyang1993](#ouyang1993)); and
the primary texts of 沈宜甲/董光璧 behind [Huang Shisheng](#huangshisheng1997)'s transmitted
count. Entries for this round that live elsewhere in this file: [袁作兴 1991](#yuanzuoxing1991)
and [曹红军 et al. 1995](#caohongjun1995) (§the (Z/2)⁶ algebra), [李尚信 2007](#li2007),
[黃沛榮](#huangpeirong).*

<a id="suli2019"></a>
- **Sun Li 孙利 and Zhang Pei 张沛** (2019). "Lun «Zhouyi» gujing guaxu gouzao de shuxue yuanli —
  xiantian liushisi gua dao jinben guaxu de huanfang tuiyan"
  论《周易》古经卦序构造的数学原理——先天六十四卦到今本卦序的幻方推演. *Zhouyi yanjiu* 周易研究
  2019(2): 5–13. ⭐ The most consequential paper of the round. Builds an **order-8 magic square**
  from the 先天 ordinals of the 64, requiring 非覆即变 pairs vertically adjacent and complements
  adjacent where possible; iterative renumbering along the shortest of his several derivation paths
  produces nine magic squares and nine diagrams before cycling, and the **fifth**, expanded
  horizontally, is the received 上經 30 / 下經 34. He calls this 「目前所知的今本卦序最简单的构造原则」. **He states non-uniqueness himself, twice**
  (推演路径…有很多种; 推演所得的卦序**并不唯一**) — in context the multiplicity is the nine
  candidate squares of his shortest path plus path multiplicity, resolved by a non-mathematical
  criterion (幻方五 恰居于正中, read as 尚中). **Nine is the period of that one walk, not a count of
  anything**: he says other walks from the same start have periods 「多于九个」, and his §四 exhibits a
  second starting square (「B 型幻方一」) meeting the same three features — 幻和 260, 非覆即变 pairs
  vertically adjacent, complements adjacent where possible with every column four 变卦 pairs — whose
  shortest walk has period **fifteen**, with the received order at position eight; he prefers 幻方一
  only because nine is shorter (「更胜一筹」). Intersections: 非覆即变 is exactly C1; 「互补数尽可能上下
  相邻」 states C3's content as an *extremal* principle rather than a threshold — **but only of his
  first square**. His renumbering step gives every hexagram the number 65 − n of its 非覆即变 partner,
  so from the second square onward the 互补 half of 「非覆即变且互为补数」 is entailed by the 非覆即变
  half and carries no independent bitwise content: the principle is stage-1 scaffolding, and his
  construction places **no complement-proximity constraint on its output sequence**. C3's threshold
  therefore gains no derivation from this model and remains an extraction — which narrows the
  intersection with C3 rather than widening it, and sharpens rather than weakens the prior-negative
  credit below. (The entailment is checkable from his own 迭代 and 拓扑 steps. A fuller measurement of
  the complement-proximity range his model can attain is held in `roae-private`; no figure from it is
  stated here, because its gate script is not published — see the standing rule that no figure ships
  ahead of its reproduction command.) The magic-square model has no counterpart in this project.
  **He never counts orderings** (verified against the full text; the sole 穷尽 hit concerns
  exhausting derivation starting points). His stated
  non-uniqueness is credited as a prior negative in the
  [#uniqueness-conjecture](#uniqueness-conjecture) note — a qualitative statement, in his own
  words. [Li Shangxin's](#li2007) reply in the same issue (2019(2): 14–15, cont. 26, read
  first-hand) attaches a question mark to his own earlier determination claim; suggests, without
  carrying it out, that other base orderings (e.g. 《乾坤凿度》's 古文八卦) might derive the same
  sequence; and replaces 孙利's 尚中 selection rule with a screening by 象数规律 and 思想意蕴 — a
  second non-mathematical selection step, not a count. His remark is **input-side** (other premises
  might reach the same sequence) where 孙利's non-uniqueness is output-side (one premise reaches many
  sequences), so it does not widen the sequence multiplicity.
  [read in full; adjudicated]
<a id="suli2019b"></a>
- **Sun Li 孙利 and Sun Xiangdong 孙祥栋**, ed. Zhang Pei 张沛 (2019b). "Jinben guaxu dao «Zagua» guaxu de
  huanfang tuiyan" 〈今本卦序到《杂卦》卦序的幻方推演〉. *Zhouyi yanjiu* 周易研究 2019(6): 21–29. The same
  magic-square walk from the received order to the 《杂卦》 order (fifteen squares; the eighth, with every
  hexagram's trigrams exchanged, read in pairs); checked here to reproduce that order, but the walk has free
  choices at its steps, so it is a path to a known target, not a derivation. **No count.**
  [read in full]
<a id="sunxiangdong2020"></a>
- **Sun Xiangdong 孙祥栋 and Sun Li 孙利**, ed. Zhang Pei 张沛 (2020). "Xiantian liushisi gua dao boshu
  guaxu de huanfang tuiyan" 〈先天六十四卦到帛书卦序的幻方推演〉. *Zhouyi yanjiu* 周易研究 2020(5): 56–64.
  The same walk from the 先天 ordinals to the Mawangdui order (eleven squares; the sixth expanded); checked
  here to reproduce this project's array, but the walk has free choices at its steps (orientation,
  arrangement), so it is a path to a known target, not a derivation. **No count.** [read in full]

<a id="chenzhuangwei2007"></a>
- **Chen Zhuangwei 陳壯維** (2007). 《"方陣"卦序的構擬及《周易》初始形態研究》 [Doctoral
  dissertation, Jilin University, 292 pp.]. Computes 64! and 62! with correct 30-digit mantissas;
  carries **8!×8! = 1,625,702,400** for the 方陣 (matrix) form — quoted from
  [Huang Shisheng 1997](#huangshisheng1997), who attributes it to 沈宜甲/董光璧 — and adds
  **7!×7! = 25,401,600** for the matrix form with 乾 first in both trigram orders; poses
  「這麼一個極大數目的排列可能性，為什麼《周易》是目前這個排序？」 verbatim. His §3.4 is a
  **completed exhaustive constrained search over a curated family** (10 trigram orderings → 55
  principal sequences → 880 → 4 → 1 survivors against his stated 通例), and his §3.5 asserts
  hedged (基本上) near-total position-determination for his square form under those 通例. His
  counts are closed-form independent-choice cardinalities plus a 55-member hand exhaustion —
  disjoint in kind from the exact and estimated counts of constraint systems admitting no closed
  form reported in [TR-11](../reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md) and
  [TR-4](../reports/TR4_SIZE_OF_THE_SPACE.md), and cited in TR-11's prior-art chain. [read in
  full; adjudicated, re-checked]

<a id="huangshisheng1997"></a>
- **Huang Shisheng 黄石聲** (1997). "Wen Wang zuo «Zhouyi» guaxu zhi tansuo"
  文王作《周易》卦序之探索. *Yindu xuekan* 殷都學刊 1997(2): 20–23
  (doi:10.16140/j.cnki.ydxk.1997.02.005). Carries the matrix-form count **1,625,702,400 = 8!×8!**,
  attributed to 沈宜甲/董光璧, with the remark 「只有當上下卦都定好次序，才是唯一的64種排法」.
  ⚠ **The primary has not been consulted.** 沈宜甲/董光璧 are named here on Huang's authority, not
  from the source. 董光璧《易图的数学结构》(上海人民出版社 1987, 139 pp; OCLC 21527099, LCCN
  89176569) was requested via interlibrary loan on 2026-08-25 — narrowed to a chapter/table-of-
  contents scan rather than the full book — and the request was **cancelled 2026-09-03, "unable to
  find a library to fill"**. A grep of every held source finds the figure only in the two
  transmitters above; no held work carries it with a page cite. The arithmetic itself is
  elementary and independently verified here (8! = 40,320; 8!² = 1,625,702,400), so nothing in
  this project depends on the attribution — but the attribution is second-hand and is recorded
  as such.
  ⚠ **The universe of the count is stated by his second sentence, not his first.** 「六十四卦如果任
  意排列，那就将有1625702400种排法。只有当上下卦都定好次序，才是唯一的64种排法」 (p. 21): the
  arrangements counted are those generated by an ordering of the upper trigrams and an ordering of
  the lower trigrams — 任意 ranges over those two orderings — and 8!×8! is exact for that scheme,
  which Chen Zhuangwei (2007) names the 方陣 count. Read alone, the first sentence would suggest
  unrestricted arrangement (64!); and the later 「姬昌從六十四卦十六億多種排法中，唯獨選出…」 uses
  the figure as rhetorical motivation for a claim about 文王's intent, not as a posed research
  problem. He never names the matrix form, gives no factorisation and derives nothing: **he quotes;
  he does not derive** — prior art for a transmitted closed-form count of the
  trigram-order-parametrised space (see TR-11's prior-art chain). States C1 as 「二二相耦，非覆即變」,
  crediting 韓康伯/孔穎達. The 沈宜甲/董光璧 primaries remain unread, so wording beyond "as reported
  by Huang 1997" is not asserted. *(Until 2026-09-04 this entry said he "labels the figure the count
  of arbitrary arrangements — which is false"; that read his first sentence without the second and is
  withdrawn; see [CORRECTIONS.md](CORRECTIONS.md).)* [obtained and read first-hand;
  adjudicated; characterisation corrected]

<a id="guanxiaosi1995"></a>
- **Guan Xiaosi 管小思** (1995). "Guanyu guaxiang de shuxue he xitong moxing…"
  關於卦象的數學和系統模型以及八卦圖和卦爻詞原理的討論. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) *Shanghai tiedao xueyuan xuebao* 上海鐵道學院學報 16(1): 113–123.
  — (2004). "«Yigua» de xu jiegou shuxue moxing zai duice lilun zhong de yingyong"
  「易卦」的序結構數學模型在對策理論中的應用. *Zhouyi yanjiu* 周易研究 2004(1): 61–74. *(This
  project's records long carried a misspelling of his name, which is why the author was
  unfindable until August 2026 — see [CORRECTIONS.md](CORRECTIONS.md).)* The 1995 paper is the mathematical
  foundation of his programme; its only counting-vocabulary hit is a state classification. Its single
  sentence about the received order is 孔穎達's 非覆即變 pairing restated as a control-system
  rationale (「《周易》排卦的次序总是在一切可能的情况下将互相颠倒的两卦排在一起」), and its 「文王圖」
  is the eight-trigram Later-Heaven circle, not a diagram of the 64-sequence. The
  2004 paper is **not mathematics of the sequence**: a systems/TCM correspondence framework
  mapping behavioural state-triples onto 八卦, deriving eight tactical postures, and labelling the
  三十六計 with hexagram names — its 序結構 is the author's own dominance order among those eight
  states, which he notes 「均不具有代数序结构中的传递性关系」; zero counting-vocabulary hits, the
  cleanest negative in the
  corpus (responsible editor: 李尚信). **Neither paper counts orderings or treats the received
  order as a combinatorial object** — reviewed-and-negative, confirmed at content level from
  fresh text extractions. [read in full; adjudicated; both papers re-read from
  page images, characterisation of the 2004 title corrected, verdict unchanged]

<a id="shiningzhong2011"></a>
- **Shi Ningzhong 史寧中** (2011). "Cong bagua dao liushisi gua: Shilun «Zhouyi» de siwei luoji" 從八卦到六十四卦：試論《周易》的思維邏輯. *Zhexue
  yanjiu* 哲學研究, August 2011 — with 163 citations, the most-engaged paper held in this round. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) Classical
  numerology; **does not count orderings**. ⚠ Its clause 「似乎还是随意的」 is, in context, a
  **foil** for his conclusion that the order *was* thought out (on 象); it must not be quoted as
  an under-determination prior negative without the full sentence and his conclusion, and it is
  not banked as one here. [read in full; adjudicated]

<a id="caifeizhou2020"></a>
- **Cai Feizhou 蔡飛舟** (2020). "Lun Li Tingzhi «Biangua fandui tu» yu «Liushisi gua xiangsheng
  tu»" 論李挺之《變卦反對圖》與《六十四卦相生圖》. *Haidai xuekan* 海岱學刊 2020(1). Confirms
  this project's reading that 李挺之's diagrams **do not compose** the two operations (term
  profile: 反對 176 · 變對 2 · 錯綜 0). Quotes [邵雍](#shaoyong)'s explicit counted
  classification of the 64 under reversal — in the wording 「不易者八，反復者二十八，三十六變而成
  六十四」, where the 四庫 primary (read first-hand) has 之象/反易者; the edition variance is
  recorded and nothing numeric rests on 蔡's wording. Counts **classes**, not orderings. [read in
  full; adjudicated]
<a id="lizhen2020"></a>
- **Li Zhen 李震** (2020). "Cong guabian dao chenggua — Li Zhicai, Shao Yong yixue zai renshi" 从卦变到成卦——李之才、邵雍易学再认识.
  *Zhouyi yanjiu* 周易研究 2020(3): 45–53. Independently of [蔡飛舟](#caifeizhou2020) (李震's notes cite 郭彧 1998 (p. 47), 林忠军 (pp. 46–47), 朱伯崑, 張行成 and 黃畿 (p. 50), not 蔡; both appeared in 2020), describes 李之才's
  變卦反對圖 (pp. 48–50) as two-line exchange plus reversal (反对 as 「两卦卦象彼此颠倒」, 28 pairs + 8 fixed, p. 49) with no complement operation
  (term profile: 反对 50, or 52 in the CNKI text layer · 变对 0 · 旁通 0 · 错综 0), and argues 邵雍 kept only the reversal core of it (p. 51). Corroborates this project's
  reading that neither composes the two operations. Counts classes and figures, never orderings. [read in full from
  open-access reposts; page numbers from the paginated CNKI PDF]

<a id="liuyongkun2024"></a>
- **Liu Yongkun 刘永昆** (2024). 朱元昇「三《易》」學說研究 [Doctoral dissertation, Shandong
  University, 206 pp.]. Enumerates **all twelve** of [朱元昇](#zhuyuansheng)'s four-hexagram
  quadruples — the same twelve exact K₄ orbits `python3 verify.py --check-zhu-yuansheng`
  validates — and states the counted partition of the 64 as **二十组** (twenty groups), on the
  basis of Zhu's 《六十四卦先后天变反对图》; stated philologically, with no group-theoretic
  language (verified). Modern corroboration of the completeness of the Zhu Yuansheng cession; the
  completeness observation is his record of Zhu, not anything of this project's. *(A first read
  note searched only the vocabulary 二十對 and missed his 二十组 — corrected in the 2026-08-27
  adjudication.)* [read in full; adjudicated]

<a id="wanglindong2024"></a>
- **Wang Lindong 王林棟** (2024). 吳澄易學的新建構 [Doctoral dissertation, Shandong University, (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)
  185 pp.]. Quotes [吳澄](#wucheng)'s counted form (二十對) verbatim and explicates the
  two-or-four dichotomy; **class counts only, never a count over orderings**. Corroborates the
  Wu Cheng cession. [read in full; adjudicated]

---

## Methodological and algorithmic citations

### Enumeration algorithms

<a id="hierholzer1873"></a>
- **Hierholzer, Carl** (1873). "Ueber die Möglichkeit, einen Linienzug ohne Wiederholung und ohne Unterbrechung zu umfahren." *Mathematische Annalen* 6(1): 30–32. [doi:10.1007/BF01442866](https://doi.org/10.1007/BF01442866) Eulerian-circuit algorithm, used by ROAE's randomized de Bruijn sampler.
<a id="fisher-yates1938"></a>
- **Fisher, R. A. and Yates, F.** (1938). *Statistical Tables for Biological, Agricultural and Medical Research*, Oliver & Boyd, London. Fisher-Yates shuffle algorithm, used in `--null-random` and `--null-pair-constrained`. ⚠ **[CORRECTED 2026-09-01 — this entry paired the 1938 date with an edition label naming a later printing, gave that edition neither its own year nor a page or table locator, and so could not be resolved to a specific text. The label is dropped; the 1938 date and the `fisher-yates1938` anchor are unchanged, keeping the inbound link from [HISTORY.md](HISTORY.md) live. No locator for the shuffle has been checked against a held copy, so none is asserted.]**
<a id="burnside-cauchy-frobenius"></a>
- **Burnside / Cauchy–Frobenius orbit-counting lemma** (standard; see Burnside, W., *Theory of Groups of Finite Order*, Cambridge University Press, 1897). The orbit-counting identity (|orbits| = average number of fixed points over the group) underlying ROAE's symmetry-quotient exact count in [TR-11](../reports/TR11_EXACT_COUNTING_BY_SYMMETRY_QUOTIENT.md).
<a id="mckay1998"></a>
- **McKay, Brendan D.** (1998). "Isomorph-free exhaustive generation." *Journal of Algorithms* 26(2): 306–324. Canonical-representative / isomorph-free generation tradition; the lineage ROAE's canonical-mask orbit enumeration follows (TR-11).
<a id="ryser1963"></a>
- **Ryser, Herbert J.** (1963). *Combinatorial Mathematics*. Carus Mathematical Monographs 14, Mathematical Association of America. The inclusion–exclusion formula for the permanent; with Karp (1982) and Björklund–Husfeldt (2006), the lineage of the signed inclusion–exclusion counter that `verify.c --ie-spec` uses, not invents ([FULL31_EXACT_AGGREGATES.md](../reports/FULL31_EXACT_AGGREGATES.md); Codex final review, F11-019#4).
<a id="karp1982"></a>
- **Karp, Richard M.** (1982). "Dynamic programming meets the principle of inclusion and exclusion." *Operations Research Letters* 1(2): 49–51. Inclusion–exclusion counting of Hamiltonian paths in polynomial space.
<a id="bjorklund-husfeldt2006"></a>
- **Björklund, Andreas and Husfeldt, Thore** (2006). "Inclusion–exclusion algorithms for counting set partitions." *Proceedings of the 47th IEEE Symposium on Foundations of Computer Science (FOCS 2006)*, 575–582.

### Random number generation

<a id="marsaglia2003"></a>
- **Marsaglia, George** (2003). "Xorshift RNGs." *Journal of Statistical Software* 8(14): 1–6. [doi:10.18637/jss.v008.i14](https://doi.org/10.18637/jss.v008.i14) Xorshift64 variant used in `--null-random` and `--null-pair-constrained`.

### Statistical methodology

<a id="wilson1927"></a>
- **Wilson, E. B.** (1927). "Probable inference, the law of succession, and statistical inference." *Journal of the American Statistical Association* 22: 209–212. [doi:10.1080/01621459.1927.10502953](https://doi.org/10.1080/01621459.1927.10502953) Wilson score interval, used for confidence intervals on the null-model proportions.
<a id="bonferroni1936"></a>
- **Bonferroni, Carlo Emilio** (1936). "Teoria statistica delle classi e calcolo delle probabilità." *Pubblicazioni del R Istituto Superiore di Scienze Economiche e Commerciali di Firenze*. Bonferroni correction for multiple testing.
<a id="hanley-lippmanhand1983"></a>
- **Rule of Three** for upper bounds on zero-observed-event rates: see Hanley & Lippman-Hand (1983), "If nothing goes wrong, is everything all right? Interpreting zero numerators." *JAMA* 249(13): 1743–1745. [doi:10.1001/jama.1983.03330370053031](https://doi.org/10.1001/jama.1983.03330370053031)
<a id="knuth1975"></a>
- **Knuth, Donald E.** (1975). "Estimating the efficiency of backtrack programs." *Mathematics of Computation* 29(129): 121–136. The tree-size / backtrack-cost estimator — ROAE's load-bearing statistical instrument for the search-space size ([TR-4](../reports/TR4_SIZE_OF_THE_SPACE.md)) and the exact-count cross-witness (TR-9, TR-11).
<a id="purdom1978"></a>
- **Purdom, Paul Walton, Jr.** (1978). "Tree size by partial backtracking." *SIAM Journal on Computing* 7(4): 481–491. [doi:10.1137/0207038](https://doi.org/10.1137/0207038) The partial-backtracking generalisation of [Knuth 1975](#knuth1975) (Knuth is its single-path w=1 special case): it follows `w` children per node down to a cutoff depth, trading probes for variance while staying unbiased for any `(w, cutoff)`. Implemented in `solve.c` as the `--purdom` estimator worker (Q-389) and cited in that mode's runtime banner. **Added 2026-09-04** (Codex v2 `solve.c:5190`): the estimator carried this citation in source — comment and runtime string — with the volume/issue wrong as *7(2)* and no entry in this registry at all. Both source sites were corrected to 7(4) in the same commit. A load-bearing runtime citation absent from the registry that exists to keep citations right is the root defect; the wrong issue number was only its symptom.

*(Added 2026-08-06 — citation audit: the Bayes-factor machinery (TR-2 / F11), the FDR
correction-family disclosure, the runs test, and the effect-size reporting were all in use
without named sources.)*

<a id="jeffreys1961"></a>
- **Jeffreys, Harold** (1961). *Theory of Probability* (3rd ed.). Oxford University Press. Appendix B's Bayes-factor evidence grades are the ancestor of the decision bands used in [TR-2](../reports/TR2_THE_RULES_CONFLICT.md) §"Pre-registration discipline" and the F11 framework ([reports/evidence/f11/](../reports/evidence/f11/RESULTS.md)). **Provenance caveat:** ROAE's frozen bands (BF > 10 "substantial", BF > 100 "strong") are a project convention loosely following Jeffreys, **not a quotation of his table** — Jeffreys' own "substantial" grade is ≈3.2–10, and the Kass–Raftery scale (below) places "strong" at 20–150. See the band-provenance note in TR-2 §"Pre-registration discipline".
<a id="kass-raftery1995"></a>
- **Kass, Robert E. and Raftery, Adrian E.** (1995). "Bayes Factors." *Journal of the American Statistical Association* 90(430): 773–795. [doi:10.1080/01621459.1995.10476572](https://doi.org/10.1080/01621459.1995.10476572) The standard modern reference for Bayes-factor interpretation scales, cited alongside Jeffreys in the band-provenance note; its "strong" band (20–150) also differs from ROAE's frozen convention.
<a id="benjamini-hochberg1995"></a>
- **Benjamini, Yoav and Hochberg, Yosef** (1995). "Controlling the False Discovery Rate: A Practical and Powerful Approach to Multiple Testing." *Journal of the Royal Statistical Society, Series B* 57(1): 289–300. [doi:10.1111/j.2517-6161.1995.tb02031.x](https://doi.org/10.1111/j.2517-6161.1995.tb02031.x) The FDR correction in the suite's correction-family disclosure ([METHODS.md](../reports/METHODS.md) §"Correction-family disclosure"; [TR-8](../reports/TR8_REORDERING_REVISITED.md), [TR-10](../reports/TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md)) — the counterpart to the Bonferroni FWER family the suite applies throughout.
<a id="wald-wolfowitz1940"></a>
- **Wald, Abraham and Wolfowitz, Jacob** (1940). "On a Test Whether Two Samples are from the Same Population." *Annals of Mathematical Statistics* 11(2): 147–162. [doi:10.1214/aoms/1177731909](https://doi.org/10.1214/aoms/1177731909) The runs test applied to the difference wave in `roae.py` and reported in [CRITIQUE.md](CRITIQUE.md) §Summary.
<a id="cohen1988"></a>
- **Cohen, Jacob** (1988). *Statistical Power Analysis for the Behavioral Sciences* (2nd ed.). Lawrence Erlbaum Associates. Cohen's d effect sizes, reported alongside percentiles in `roae.py`'s entropy and complement-distance analyses ([CRITIQUE.md](CRITIQUE.md) §Summary).

### Equivariance / symmetry arguments

*(Added 2026-07-30 — resolves a dangling pointer: `lean/README.md` and `lean/KingWen.lean`'s
equivariance-ceiling hedges said "see CITATIONS.md" for Curie/Smidt, but no entries existed here.)*

<a id="curie1894"></a>
- **Curie, Pierre** (1894). "Sur la symétrie dans les phénomènes physiques, symétrie d'un champ
  électrique et d'un champ magnétique." *Journal de Physique Théorique et Appliquée* 3(1): 393–415.
  Curie's principle — the symmetry of causes reappears in effects — is the *argument* underlying the
  equivariance ceiling in `lean/KingWen.lean` (an output law that is a function of a G-invariant score is constant on each orbit — the theorem's hypothesis; an invariant score alone, with a tie-break by enumeration
  order, is not covered (scoped; [CORRECTIONS](CORRECTIONS.md) CX-35T-G) — so no such generator can concentrate on a single orbit element,
  P ≤ 1/|orbit|). **No novelty is claimed for the argument**; ROAE's contribution is bounded to its
  instantiation at the King Wen record orbit (the 1/24 constant riding on `twins_24_records`) and
  the machine-checked formalization.
<a id="smidt2021"></a>
- **Smidt, Tess E.; Geiger, Mario; Miller, Benjamin Kurt** (2021). "Finding symmetry breaking order
  parameters with Euclidean neural networks." *Physical Review Research* 3, L012002.
  [doi:10.1103/PhysRevResearch.3.L012002](https://doi.org/10.1103/PhysRevResearch.3.L012002)
  The equivariant-ML symmetry-breaking literature that works Curie's principle out explicitly in the
  modern setting; the two companion treatments the lean hedge also names: "Symmetry Breaking and
  Equivariant Neural Networks" ([arXiv:2312.09016](https://arxiv.org/abs/2312.09016)) and "Improving
  Equivariant Networks with Probabilistic Symmetry Breaking"
  ([arXiv:2503.21985](https://arxiv.org/abs/2503.21985)).

### SAT solving, proof checking, and certified model counting

*(Added 2026-07-31 — the SAT/certificate layer (`sat.py`) used these tools but had not
formally cited them. The TR-2 conflict theorem, the rigidity/C3 CNF gates, and the
certified-counting checks rest on this stack.)*

<a id="sinz2005"></a>
- **Sinz, Carsten** (2005). "Towards an Optimal CNF Encoding of Boolean Cardinality
  Constraints." In *Principles and Practice of Constraint Programming (CP 2005)*, LNCS 3709.
  The sequential-counter cardinality encoding used in `sat.py`.
<a id="kissat2022"></a>
- **Biere, Armin; Fleury, Mathias** (2022). "Gimsatul, IsaSAT and Kissat Entering the SAT
  Competition 2022." In *Proc. of SAT Competition 2022 — Solver and Benchmark Descriptions*,
  University of Helsinki. [hdl:10138/359079](http://hdl.handle.net/10138/359079). The Kissat
  SAT solver used to decide the conflict-theorem and rigidity instances.
<a id="drattrim2014"></a>
- **Wetzler, Nathan; Heule, Marijn J. H.; Hunt, Warren A.** (2014). "DRAT-trim: Efficient
  Checking and Trimming Using Expressive Clausal Proofs." In *Theory and Applications of
  Satisfiability Testing (SAT 2014)*, LNCS 8561. The DRAT proof checker that independently
  replays every UNSAT certificate (removing us from the trust chain for the claim that each archived CNF is unsatisfiable — not for the claim that the CNF encodes the rule the prose names; see `reports/certificates/README.md`, scope note).
<a id="cakelpr2021"></a>
- **Tan, Yong Kiam; Heule, Marijn J. H.; Myreen, Magnus O.** (2021). "cake_lpr: Verified
  Propagation Redundancy Checking in CakeML." In *Tools and Algorithms for the Construction and
  Analysis of Systems (TACAS 2021)*, LNCS 12652, 223–241.
  [doi:10.1007/978-3-030-72013-1_12](https://doi.org/10.1007/978-3-030-72013-1_12). The formally
  verified LRAT checker behind the "verified checker" claims for the archived certificates in `reports/certificates/`: its
  `machine_code_sound` theorem, machine-checked in HOL4 down to the x64 machine code, is what is
  being cited whenever an archived certificate is said to rest on a *formally verified* checker, and is what
  makes drat-trim an **untrusted elaborator** in the `drat-trim … -L <lrat>` → `cake_lpr` chain. Two other formally verified checkers are cited for the per-piece checks behind the certified counts in [SAT_CLI.md](SAT_CLI.md) NOTES: the Lean 4 checker shipped with CPOG ([Bryant et al. 2023](#cpog2023)) and the LRAT checker shipped with Lean 4 ([de Moura and Ullrich 2021](#demoura-ullrich2021)); those checkers accepted each piece, and the sum is not theirs (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37A-A, CX-37C-Y).
  The theorem's conclusion is about the CNF the checker parses, so it does not speak to whether
  that CNF encodes the intended claim. Journal version: *International Journal on Software Tools
  for Technology Transfer* 25(2):167–184 (2023),
  [doi:10.1007/s10009-022-00690-y](https://doi.org/10.1007/s10009-022-00690-y).
<a id="d4-2017"></a>
- **Lagniez, Jean-Marie; Marquis, Pierre** (2017). "An Improved Decision-DNNF Compiler."
  In *Proc. IJCAI 2017*. The D4 knowledge compiler underlying the certified model-counting checks.
<a id="cpog2023"></a>
- **Bryant, Randal E.; Nawrocki, Wojciech; Avigad, Jeremy; Heule, Marijn J. H.** (2023).
  "Certified Knowledge Compilation with Application to Verified Model Counting." In *Theory and
  Applications of Satisfiability Testing (SAT 2023)*, LIPIcs vol. 271.
  [doi:10.4230/LIPIcs.SAT.2023.6](https://doi.org/10.4230/LIPIcs.SAT.2023.6). The CPOG
  certified-proof framework (built on D4, with a Lean 4 verified checker) behind the
  model-counting certificates.
<a id="demoura-ullrich2021"></a>
- **de Moura, Leonardo and Ullrich, Sebastian** (2021). "The Lean 4 Theorem Prover and Programming
  Language." In *Automated Deduction — CADE 28*, LNCS 12699: 625–635.
  [doi:10.1007/978-3-030-79876-5_37](https://doi.org/10.1007/978-3-030-79876-5_37) The Lean 4 proof
  assistant checking every machine-verified theorem in `lean/`
  ([lean/README.md](../lean/README.md); [METHODS.md](../reports/METHODS.md) §Environment). *(Added
  2026-08-06, citation audit — the proof assistant itself had gone uncited while the tools it
  checks were cited.)* Its v4.31.0 toolchain also ships the LRAT checker `Std.Tactic.BVDecide.LRAT.check`, with the soundness theorem `check_sound`, that `scripts/lratcheck/` runs for the n=12 and n=10 pieces with no models and for their cover certificates ([SAT_CLI.md](SAT_CLI.md) NOTES).
<a id="lammich2017"></a>
- **Lammich, Peter** (2017). "Efficient Verified (UN)SAT Certificate Checking." In *Automated Deduction —
  CADE 26*, LNCS 10395, 237–254. [doi:10.1007/978-3-319-63046-5_15](https://doi.org/10.1007/978-3-319-63046-5_15).
  Cited only: not used here; the reason is in [reports/certificates/README.md](../reports/certificates/README.md)
  §"Verification pathways". *(Added 2026-12-07, Q-1095.)*
<a id="heule-acl2-2017"></a>
- **Heule, Marijn J. H.; Hunt, Warren A. Jr.; Kaufmann, Matt; Wetzler, Nathan** (2017). "Efficient,
  Verified Checking of Propositional Proofs." In *Interactive Theorem Proving (ITP 2017)*, LNCS 10499,
  269–284. [doi:10.1007/978-3-319-66107-0_18](https://doi.org/10.1007/978-3-319-66107-0_18). The LRAT
  checker verified in ACL2. Cited only: not used here (same section). *(Added 2026-12-07, Q-1095.)*
<a id="veripb-dominance2022"></a>
- **Bogaerts, Bart; Gocht, Stephan; McCreesh, Ciaran; Nordström, Jakob** (2022). "Certified Symmetry and
  Dominance Breaking for Combinatorial Optimisation." In *Proceedings of the AAAI Conference on
  Artificial Intelligence* 36(4), 3698–3707. [doi:10.1609/aaai.v36i4.20283](https://doi.org/10.1609/aaai.v36i4.20283).
  Journal version: *Journal of Artificial Intelligence Research* 77 (2023),
  [doi:10.1613/jair.1.14296](https://doi.org/10.1613/jair.1.14296). The dominance rule of the VeriPB
  proof format. Cited only: not used here (same section). *(Added 2026-12-07, Q-1095.)*
<a id="mice2022"></a>
- **Fichte, Johannes K.; Hecher, Markus; Roland, Valentin** (2022). "Proofs for Propositional Model
  Counting." In *Theory and Applications of Satisfiability Testing (SAT 2022)*, LIPIcs vol. 236, 30:1–30:24.
  [doi:10.4230/LIPIcs.SAT.2022.30](https://doi.org/10.4230/LIPIcs.SAT.2022.30). The MICE proof format
  for model counting (Definitions 27 and 28 of the paper). Cited only: not used here (same section).
  *(Added 2026-12-07, Q-1095.)*

### Information theory (description length / MDL)

<a id="rissanen1978"></a>
- **Rissanen, Jorma** (1978). "Modeling by shortest data description." *Automatica* 14(5): 465–471. Two-part minimum-description-length principle — the methodological foundation of [TR-9](../reports/TR9_PRICING_THE_CONSTRAINTS.md)'s "pricing the constraints" bit-ledger. ROAE applies this framework to the King Wen object; the two-part-code framework itself is Rissanen's (not original to ROAE).
<a id="grunwald2007"></a>
- **Grünwald, Peter D.** (2007). *The Minimum Description Length Principle.* MIT Press. Comprehensive MDL reference for the two-part code used in TR-9.

### File formats and cryptographic hashing

<a id="nist2015"></a>
- **National Institute of Standards and Technology** (2015). "Secure Hash Standard (SHS)." *FIPS PUB 180-4*. [doi:10.6028/NIST.FIPS.180-4](https://doi.org/10.6028/NIST.FIPS.180-4) SHA-256 specification, used for the canonical `solutions.bin` integrity anchor.
<a id="drat2014"></a>
- **Wetzler, Nathan; Heule, Marijn J. H.; Hunt, Warren A. Jr.** (2014). "DRAT-trim: Efficient Checking and Trimming Using Expressive Clausal Proofs." *Theory and Applications of Satisfiability Testing — SAT 2014*, LNCS 8561: 422–429. The DRAT proof format + checker underlying ROAE's UNSAT certificates (TR-2, TR-6).

### Combinatorial identities

- **van Aardenne-Ehrenfest, T. and de Bruijn, N. G.** (1951). Listed above under de Bruijn; also the reference for the BEST theorem enumeration of de Bruijn sequences: for B(2, n), the count of distinct cyclic sequences is $2^{2^{n-1}-n}$, which at n=6 gives $2^{26} = 67{,}108{,}864$ (= half of the 2^27 rooted Eulerian circuits that ROAE's `--null-debruijn-exact` enumerates).

---

## Integer Sequences (OEIS)

<a id="oeis-a102241"></a>
- **[A102241](https://oeis.org/A102241)** — King Wen binary encoding of the 64 hexagrams. ROAE's `binary_hexagrams` constants in `roae.py` and `solve.py` match it (convention: bit 0 = bottom); `tests.py` re-derives all 64 from the trigram definitions and the King Wen order. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-36J-I, CX-37H-L)

---

## Software and tool citations

- **OpenMP**, **POSIX threads** — parallelism in `solve.c`.
- <a id="zlib"></a>**zlib** (Jean-loup Gailly and Mark Adler) — [zlib.net](https://zlib.net/). DEFLATE compression library, load-bearing in `verify.c` (the v2 layer codec is per-block zlib; the build line links `-lz`) and in `solve.c`'s native-gzip live compression (`-lz` required since #169; sha-neutral storage layer, see [DEVELOPMENT.md](DEVELOPMENT.md)). *(Added 2026-08-06, citation audit.)*
- **GCC** (GNU Compiler Collection) with `-O3`. Specific version and build flags documented in [DEVELOPMENT.md](DEVELOPMENT.md).
- **Python 3.x standard library** (no third-party dependencies used in `solve.py`, `roae.py`, `verify.py`, `sat.py`). *(Scoped 2026-09-02, prose lane: true of every default and reproduction path, and of `roae.py` and `sat.py` outright; `solve.py`'s P2 population post-processing modes and `verify.py --check-t5-c3` lazily import `numpy`/`pyarrow` — plus `matplotlib` and `scikit-learn` for the plotting and density modes — inside their handlers, so they are optional features, never hard dependencies; see [DEVELOPMENT.md](DEVELOPMENT.md) §Prerequisites.)* *(Corrected 2026-08-09: this list named a fourth file, `null_compare.py`, that has never existed in the repository — an original-authorship slip present since the 2026-04-19 creation commit and untouched by every later correction to this file. The null-model surface is solve.c's `--null-*` subcommands, documented in [SOLVE_C_CLI.md](SOLVE_C_CLI.md), not a Python file. The sentence's substantive claim — stdlib-only, no third-party dependencies — was and remains true of the files that do exist.)*

---

## What is original to ROAE (to the best of this author's knowledge)

Subject to the disclaimer at the top of this document, the following are believed to be ROAE-original contributions:

1. **Partition Invariance theorem** — the guarantee that the canonical `solutions.bin` sha256 is byte-identical across **partition granularity** (one full-parallel invocation vs 56 independent single-branch invocations), thread count, and invocation mode, for **one fixed solver binary** and fixed input parameters. Formal statement in [PARTITION_INVARIANCE.md](PARTITION_INVARIANCE.md) §1; its hypothesis is enumeration to exhaustion, and for budgeted runs — which is every published canonical — invariance additionally requires the per-sub-branch budget to be pinned with `SOLVE_PER_SUB_BRANCH_LIMIT` (§3 there). Reproduction from *source* rather than from one binary is the weaker claim, holding **within the tested toolchain class documented in [DEVELOPMENT.md](DEVELOPMENT.md)** — that scope is not decoration: a rebuild of the same `solve.c` on another host is not guaranteed to give the same sha — one early canonical (d3 5.6T, `c34390c0…`) could not be reproduced from any committed source on later hosts, its cause unresolved between a build-environment difference and a since-fixed bug, while at 11.2T+ the anchor reproduces across builds, hosts and architectures and no drift attributable to the host alone is on the record (Codex fix-verification, FV-G4-C3:OOS:12041; [DEVELOPMENT.md](DEVELOPMENT.md) §"Build reproducibility"; [SOLUTIONS_FORMAT.md](SOLUTIONS_FORMAT.md) §Reproducibility). Cross-hardware and cross-region byte-identity is recorded **empirically** (item 2 below; PARTITION_INVARIANCE.md §5a), not derived from the theorem. ⚠ **[CORRECTED 2026-09-01 — this item listed hardware and region among the axes the theorem holds fixed and named no toolchain scope, promising the reader more here than the format spec and the build-reproducibility section give, and more than §1 states. It also omitted the budget condition, so it read as covering canonicals the theorem's stated hypothesis does not reach.]**
2. **4-corners validation grid** — cross-SKU, cross-region, cross-merge-algorithm empirical confirmation of partition invariance. See [HISTORY.md](HISTORY.md) and [SOLVE.md](SOLVE.md).
3. **Large-scale budgeted enumeration under the C1+C2+C3 conjunction at 10T, 100T, and 560T scale** (every sub-branch budget-limited, none exhausted — see [SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md); "exhaustive" corrected to "budgeted" 2026-08-01 to match the repo's own coverage framing; constraint set is the full C1–C5 canonical — "C1+C2+C3" in older text is legacy naming for the same population, see METHODS §"Legacy shorthand"; corrected 2026-08-01 from an earlier parenthetical of mine that asserted C1+C2+C3 was the narrower truth) — 10,525,271,997 d3 560T (sha `9a968fa2…`, 2026-06-08, **current deepest**) / 3,432,399,297 d3 100T (sha `915abf30…`) / 706,427,594 d3 10T (current canonical `b85c8871…`) / 286,357,503 d2 10T. Revealed that at three budgets the greedy boundary minimum was 4, 5 and 5 (4 at 10T, 5 at 100T, 5 at 560T with the identical set {1, 4, 21, 25, 27}; working 4-set count drops 8 → 0 across 11.2T → 560T, where the 8 is log-verified at d3 10T and the 11.2T attribution is pending archived-log confirmation (note added 2026-07-04) — see [BOUNDARY_MINIMUM.md](BOUNDARY_MINIMUM.md); corrected 2026-07-04 from an earlier "non-monotone, 4 again at 560T" reading, a survivor-counting error) and that KW sits at the C3 ceiling, not the floor, reaffirmed at 560T. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37G-L)
4. **Comprehensive null-model testing framework** — seven structured and unstructured permutation families tested via `solve.c --null-*` subroutines: de Bruijn, Gray, Latin-square, lexicographic, historical, random, pair-constrained. The pair-constrained random null has a precedent in McKenna's Monte Carlo ([McKenna & McKenna](#mckenna-mckenna1975)); the framework, its scale and the structured families are what is claimed here. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)
5. **Analytic C1 impossibility proofs** for the de Bruijn B(2, 6) family (period-4 contradiction) and the Gray code family (Hamming-1 disjoint). See [CRITIQUE.md](CRITIQUE.md).
6. **Latin-square C2 rate decomposition** — analytic explanation of the 57.96% rate as a function of row-permutation class (Hamiltonian-path popcount distribution in the 3-cube). See [CRITIQUE.md](CRITIQUE.md).
7. **Partition-stability analysis** — the finding that boundaries {25, 27} are in every working 4-boundary set in both 10T analyses (d2 `a09280fb…` and d3 `f7b8c4fb…`), while the other two boundaries are partition-dependent.
8. ~~**Mawangdui C2 observation** — that the ancient silk-text ordering accidentally satisfies C2 (zero 5-line transitions) while failing C1 and C3.~~ **WITHDRAWN 2026-07-05**: this was an artifact of an erroneous Mawangdui array (see the erratum in §Mawangdui above). The authentic ordering (Shaughnessy 2022, Table 11.2) has exactly one 5-line transition, at a trigram-octet seam. The replacement observation — that Mawangdui's sole C2 breach sits exactly at a mechanical block boundary — is noted but not claimed as novel.
9. **C3 total complement distance as a specifically quantified constraint** — 776 (= 12.125 × 64) as the King Wen value, positioning KW at the 3.9th percentile (sampled — **flagged 2026-08-01, see [SOLVE.md](SOLVE.md) §Rule 3; the novelty claim stands on 776 itself, not on this percentile**) within orderings satisfying the other constraints (C1+C2+C4+C5; scope label corrected 2026-07-22 — the exact bare C1&C4-null tail is 8.1%).
10. **Format v1 `solutions.bin`** — canonical binary format with 32-byte header + 32-byte records, designed for partition-invariant sha256 reproducibility.

Each of the above claims to originality is **tentative** — if you find prior work establishing any of them, please contact the author and this document will be updated.

<a id="uniqueness-conjecture"></a>
## The "Uniqueness Conjecture" — attribution note (added 2026-07-11)

The conjecture refuted in [TR-4](../reports/TR4_SIZE_OF_THE_SPACE.md) — that the published constraints
uniquely determine the King Wen sequence — carries a name **coined by this project**, and honesty
requires saying who actually held it. To our knowledge, **no author asserted in so many words that the
C1–C7 constraint inventory pins down the sequence**. What the refutation decides is:

- **The strong reading of the literature's derivation-flavored claims.** Several programs present the
  sequence as derivable from structural principles — most prominently [Cook (2006)](#cook2006), whose
  monograph is titled *…Derivation of the Book of Changes Hexagram Sequence* and derives the full
  sequence within his own framework. Each such program invokes principles beyond the C1–C7 inventory
  tested in TR-4, so the refutation does **not** contradict any of those works as stated; it decides the
  narrower, natural question their framing raises — whether the published constraint system alone
  determines the sequence. It does not: ≈5.2×10³¹ orderings survive C1–C7.
  **The closest direct assertion located to date** *(upgrade applied 2026-08-29 under this note's
  own standing invitation, after the first-hand read)* **is [Li Shangxin (2007)](#li2007)**, who
  makes unique determination of position the criterion a construction-rule system must meet —
  disqualifying rival accounts that "cannot uniquely fix the positions of all or most hexagrams" —
  and asserts his own principle system determined each hexagram's position. His inventory is his
  own, not C1–C7; his claim is hedged ("all or most"), presented without an end-to-end derivation,
  and accompanied by no count of any solution space; and his 2019 qualification retreats from what
  the 2007 thesis asserted to what its own derivations had demonstrated (see [#li2007](#li2007)).
  The refutation in TR-4 therefore does not contradict his thesis as stated; it decides the
  question his criterion raises for the published constraint system. [Chen Zhuangwei
  (2007)](#chenzhuangwei2007) joins the same hedged-assertor genus for his square form (基本上,
  under his own 通例).
- **This project's own early working hypothesis.** ROAE's discovery phase operated on the assumption
  that the extracted constraints might isolate King Wen at scale; the measurement refuted our own
  expectation along with the strong reading.

**Prior negatives (appended 2026-07-30, novelty-gate review).** The refutation's *direction* has
substantial prior support — several authors asserted or conceded under-determination before ROAE
measured it: [Ouyang Weicheng (1990)](#ouyang1990) stated the sharpest form (no intrinsic order; an
ordering must be imposed by added conditions), having himself in 1987 denied the sequence any
mathematical structure at all (a denial he reversed by 1990 — see the [#ouyang1992](#ouyang1992)
entry); [Zhang Qingyu's (1998)](#zhang1994) orbit analysis conceded it could not fix the 48 散卦
within his framework (his 2000 sequel proposes a completion); and [Suenaga (2012)](#suenaga2012)
reported finding no rule that fixes the King Wen sequence. [Sun Li 孙利 (2019)](#suli2019)
(《周易研究》 2019(2): 5–13, with Zhang Pei 张沛) states the same under-determination from the
constructive direction *(appended 2026-08-29)*: his magic-square derivation of the received
sequence "is not unique" (推演所得的卦序并不唯一) — the iteration yields nine candidate squares
along his shortest path (he notes longer paths, and a second admissible starting square with
fifteen), each expanding to a sequence — and his selection of the received one rests on an explicitly
non-mathematical criterion (its central position, read as 尚中); Li Shangxin 李尚信 (2019, same
issue, 14–15, cont. 26), replying, (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) attached a question mark to his own earlier claim that his principles
derive the sequence (「似乎就有必要打上一个问号了」). All of these are qualitative/speculative
statements; ROAE's contribution is the measurement (≈5.2×10³¹ C1–C7 survivors). None of them
asserted the *positive* conjecture (that the published constraint inventory pins down the sequence),
so the attribution note above stands.

If you know of prior work asserting constraint-determinism of the sequence directly, please report it
and this note will be upgraded to a direct attribution.

## Attributed candidate rules under population test (2026-07-02)

The following King Wen structural rules are **externally attributed** — ROAE did not discover them. ROAE's
contribution is limited to formalizing each rule in the C1–C5 pair representation and measuring the fraction
of the constraint-satisfying population that exhibits it (unbiased weighted-Knuth estimation). Any future
promotion of these rules into the formal constraint system carries these credits.

- **Final-pair anchor** (the perfectly-alternating pair closes the sequence) and **first-7-pairs level
  coverage** (the first seven pairs exhibit all seven yang-count levels): **Cook, Richard S.,** *Classical
  Chinese Combinatorics: Derivation of the Book of Changes Hexagram Sequence*, STEDT Monograph Series 5,
  Berkeley, 2006 (his subset-sB terminal rule and "seven levels" opening constraint). For a critical
  review of Cook's derivation see J. Drasny's review at biroco.com/yijing/cook.htm. The final-pair anchor's share is also counted exactly in [TR-12 §12.10](../reports/TR12_QUERY_PROGRAM.md): 0.0636 over C1∩C2∩C4∩C5 and 0.0741 under C1–C7 with C3 dropped (the latter added 2026-10-27, Q-1028).
<a id="hacker-moore2003"></a>
- **18:18 two-part class split** (18 inversion-classes in each half of the text): classical observation —
  **Zhang Xingcheng 张行成** and **Zhu Xi 朱熹** (Song dynasty, per the first-hand pass of
  [Li Shangxin (2008)](#li2008); *attribution corrected 2026-07-30 — this entry previously credited
  Zheng Qiao (c. 1104–1162), a claim the primary pass could not support: Li's treatment attributes the
  observation to Zhang Xingcheng and Zhu Xi, and Zheng Qiao does not appear*) and **Hu Yigui** (b. 1247, the 36-figure condensation as Hacker & Moore cite it — the diagram itself drawn earlier in 杨甲/毛邦翰's 六經圖 per Li 2008 p. 12, page-verified 2026-10-08; the 36-*count* itself being earlier:
  [Shao Yong](#shaoyong)); modern treatment
  **Hacker, E. & Moore, S.,** "A brief note on the two-part division of the received order of the hexagrams
  in the Zhouyi," *Journal of Chinese Philosophy* 30:2 (2003), 219–221 ([doi:10.1163/15406253-03002005](https://doi.org/10.1163/15406253-03002005)); also Cook 2006.
- **Pair-positioning parity rule** (yang-preponderant pairs at odd pair-positions, yin-preponderant at even;
  14 balanced pairs exempt; King Wen complies 16/18 with the two violations at adjacent pair positions
  22–23): **Moore, Steve,** "Structural Elements in the King Wen Sequence of Hexagrams," *Oracle Papers*
  No. 1, London, 2005 (revised from *The Trigrams of Han*, Aquarian Press, 1989, pp. 188–198), building on
  the *Dazhuan* odd=Heaven/yang, even=Earth/yin attribution. Moore also conjectured a fully-compliant
  (18/18) precursor ordering; ROAE's population measurement addresses that conjecture empirically.
- **Gender/position-parity rule over the 36 consolidated units** (the strongest measured literature
  discriminator at the time of the SAT work, ×11,364; later exceeded by the S25–28 trigram rule at
  ×5×10⁷ — see [LITERATURE_RULES_POPULATION_TESTS.md](LITERATURE_RULES_POPULATION_TESTS.md)): **Schulz, Larry J.,** "Structural motifs in the arrangement of the 64 gua in the
  Zhouyi," *Journal of Chinese Philosophy* 17:3 (1990), 345–358 — his second motif, incl. the exceptions at
  stations 25–26; elaborated by Cook 2006 (attribution corrected 2026-07-03 upon first-hand reading; Cook
  had been credited as primary). The lineage extends further back: per Schulz 2018 (fn. 42), the single
  exception to the parity rule was first recognized by **Zhu Yuansheng (13th century)**. Schulz's later
  treatments: "Structural Elements in the Zhou Yijing Hexagram Sequence," *JCP* 38:4 (2011), 639–665
  (formalizes the "exception-proves-the-rule" design principle); *Hexagrammatics: Rules and Properties in
  Binary Sequences* (Zizai, 2016) ⚠ **[CORRECTED 2026-09-01 — an edition label here duplicated the one withdrawn from the [Schulz 2016](#schulz2016) bibliography entry on 2026-08-29, where the held copy's own title page contradicts it. That withdrawal's sibling sweep was scoped to *other* files and so could not see this second occurrence inside the file the correction was written about. Label dropped; year, publisher and content unchanged.]**; "N Gua Theory" (ZiZai, 2018). The companion seasonal
  hypothesis: Schulz & Cunningham, "The Seasonal Structure Underlying the Arrangement of Hexagrams in the
  Yijing," *JCP* 17 (1990), 289–313. Schulz's first motif (balance-value pairing) and third (xiaoxi trisection,
  with Schulz & Cunningham 1988 seasonal hypothesis) are under population test as R-S2/R-S1. The pair
  structure's classical lineage runs to <a id="yufan"></a>**Yu Fan (164–233 AD)** (pangtong/fandui, via Li Dingzuo) and the
  36-unit consolidation + 18:18 reasoning to [**Lai Zhide (1525–1604)**](#laizhide);
  ⚠ recorded 2026-08-21 as a second-hand candidate; **confirmed first-hand and applied
  2026-08-29** (locus read directly from the 四庫 woodblock scan, twice, 2026-08-26/27; the count
  is arithmetic-forced — 8 + 2×28 = 64, 4 + 2×2 = 8 — and agrees with this repository's own orbit
  computation: the K₄ census 8×2 + 12×4 that `python3 verify.py --check-classical-groups` prints
  refines under reversal alone to 24 + 8 + 4 = 36). [Shao Yong](#shaoyong) (邵雍, 1011–1077; the
  觀物外篇 as transmitted) states the 8+28=36 reversal-figure **count** explicitly, with the
  matched trigram census 4+2=6→8 — some five centuries before Lai Zhide and two before Hu Yigui's
  condensation. The internal arithmetic admits only the class-count reading. The **count of the 36
  units** is therefore his; the *condensation of the received text* into 36 figures and the 18:18
  reasoning remain with the 张行成/朱熹/胡一桂 → 來知德 lineage, and the joint two-operation
  decomposition remains with [朱元昇](#zhuyuansheng)/[吳澄](#wucheng). He does not compose the
  sequence from the count, and counts no orderings. (Originally surfaced second-hand via 謝向榮
  2005 citing 皇極經世 pp. 335–337; the first-hand read confirms the count with 之象/反易者 wording
  — see [#shaoyong](#shaoyong) for the verbatim locus.) **Davis, Scott,**
  *The Classic of Changes in Cultural Context* (Cambria, 2012) and "Operating the Yijing Apparatus,"
  *The Oracle* 2:7 (1998).

## Trigram-level theorems (2026-07-11) — per-result credits

The machine-checked trigram theorems ([lean/TrigramTheorems.lean](../lean/TrigramTheorems.lean)) carry
per-result credits; the binding attribution/novelty ledger travels in the Lean file's header and is
reproduced in [TRIGRAM_STRUCTURE.md](TRIGRAM_STRUCTURE.md) §4 — this list is the bibliographic index into
this document:

- **The "9th six"** (exactly one Hamming-distance-6 transition, i.e. one boundary complementing both
  trigrams simultaneously): the *observation* is due to [McKenna & McKenna (1975)](#mckenna-mckenna1975)
  (see [MCKENNA.md](MCKENNA.md)). ROAE's contribution is the derivation from C1+C5 for **every** valid
  ordering (TG-2, `ninth_six_trigram`), turning the 560T-scale measurement into a corollary; the 9th six's
  *position* remains ordering-dependent.
- **Classical/algebraic foundations of the trigram factorization layer (TG-1)**: the ambient algebra is
  [Goldenberg (1975)](#goldenberg1975) (Theorem 4; the (654321) line-permutation framing), with
  [Schöter (1998)](#schoter1998) for the Boolean-algebra vocabulary. The placement of the 8 doubled-trigram
  ("pure") hexagrams in adjacent pairs is classical: [Lai Zhide](#laizhide) (16th c., via
  [Schulz 1982](#schulz1982)) and [Wu Deng](#wudeng)'s warp/weft skeleton (13th c., via
  [Nielsen 2003](#nielsen2003)). Nothing in TG-1 is claimed as a discovery; the contribution is the
  machine-checked lemma layer only (the three TG-1 counts are kernel `decide` since 2026-07-27,
  migrated from `native_decide` — the 2026-07-26 label correction is thereby resolved in the strong
  direction).
- **TG-3** (exactly 12 of the 48 constraint symmetries respect the trigram bipartition; ≅ S₃ × C₂):
  project-specific — the constraint-symmetry group itself is project-specific — with
  [Goldenberg (1975)](#goldenberg1975) credited for the ambient S₆-on-the-set framing. **Not** to be
  conflated with [Hershock (1991)](#hershock1991)'s group generated by complement, reversal, and trigram
  swap acting on the hexagram *set* (his 14 "families of derivation") — a different group acting on a
  different object; see [TRIGRAM_STRUCTURE.md](TRIGRAM_STRUCTURE.md) §2. No located external prior art —
  a statement about our literature search, not a novelty guarantee; corrections invited.
- **TG-4** (nuclear naturality): the nuclear map and its 64 → 16 → 4 image chain are classical (commentary
  tradition; treated in [Hershock 1991](#hershock1991) as "linking" and in [Cook 2006](#cook2006)); the
  commutation/descent lemmas are presumed classical/implicit — no discovery claimed.
- The **pangtong-successor** and **flanking-exclusion** corollaries (TG-2) appear to be new *as explicit
  propositions*, hedged: the pangtong relation across King Wen's #37–38 → #39–40 boundary may well be
  remarked in the classical or structuralist literature (Schulz's and Cook's pair-relation tables are the
  places to check before any publication claim; the pangtong pair-relation concept itself is classical —
  [Yu Fan](#yufan), 164–233 AD). Corrections invited, per the standing invitation above.

## First-principles optimality of the pairing (C1) — Radisic 2026

**Radisic, Alejandro.** "Optimal Equivariant Matchings on the 6-Cube with an Application to the King Wen
Sequence." arXiv:2601.07175 (v3, May 2026). (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) *Verification status (2026-07-26): his Lean 4 + Mathlib
artifact (the arXiv ancillary source) was independently rebuilt and re-verified by this project —
`lake build` clean on the pinned toolchain, zero `sorry`/`admit`/axiom declarations, axiom audit on the
main theorems — and the comp/rev optimality theorem is additionally machine-checked in-repo with a
kernel-only proof ([lean/HammingOptimalMatching.lean](../lean/HammingOptimalMatching.lean); see
[lean/README.md](../lean/README.md) for the full verification record, including two documented
artifact-level findings that do not affect the result).* Proves (Lean 4 + Mathlib verified) that among comp/rev
matchings on {0,1}⁶ there is a **unique Hamming-cost minimizer** — the reverse-priority rule, which is
exactly this project's `partner()` function / the C1 pairing — with cost 120 (vs 192 complement-only;
independently confirmed by our within-pair distance table 2×12+4×12+6×8 = 120); that the King Wen sequence
realizes precisely this matching; and that under the full Klein four-group the King Wen rule is recovered
as the unique Hamming-weight-preserving optimum (stable for the energy α|Δw|+βd_H whenever α > β).
**Effect on this project's claims:** C1's provenance upgrades from "classical + measured-rare" to
"classical + measured-rare + *derived as the unique optimum of a natural variational principle*" — to our
knowledge, the first *variational* (optimality-principle) first-principles derivation of any layer of the
constraint system (derivation programs in the Cook tradition derive the sequence within richer frameworks —
see the [uniqueness-conjecture note](#uniqueness-conjecture); corrections welcome), and it is Radisic's, not
ours. His weight-conservation principle is not an exact invariant of the C1 matching, and not a strengthening of
the parity-preservation lemma underlying [PARITY_ALTERNATION.md](PARITY_ALTERNATION.md): reversal preserves
Hamming weight on the 28 reversal pairs, the 4 palindromic complement pairs (eight hexagrams: Qian/Kun 6 ↔ 0, and the six of weight 2 or 4) change it by 6 − 2w,
and in his framework weight preservation is the prioritized term of the weighted objective above (α|Δw| + βd_H,
α > β) that the C1 rule minimizes — whereas the parity lemma holds exactly on all 32 pairs, both operations
preserving weight parity *(scoped 2026-10-23, Codex gpt-6-astra F03-002#1, after a Fable read of
`lean/HammingOptimalMatching.lean` scope note 4: this read "the exact-preservation strengthening of the
parity-preservation lemma")*; his K₄ matching analysis and our B₃
constraint-system symmetry group are complementary results about different objects.

## The 1979 reordering proposal — measured, and its premise re-scoped (with credit)

**McKenna, Stephen E. & Mair, Victor H.** "A Reordering of the Hexagrams of the I Ching," *Philosophy East
and West* 29:4 (October 1979), 421–441. (Distinct from McKenna & McKenna 1975.) They judged the received
order structurally indefensible beyond its local pairing and proposed a Gray-code-based replacement. Both
halves of that position have been examined, and the first is answered by measurement: population measurement finds discriminating structure
far beyond pairing (rules to ×11,364 rarity, measured under the ≤2-violations convention and robust to the source-stated exception form — see
[LITERATURE_RULES_POPULATION_TESTS.md](LITERATURE_RULES_POPULATION_TESTS.md)). The Gray-code replacement is not refuted: no *fully
smooth* ordering (every adjacent transition one line) can realise a complement/inversion pairing ([CRITIQUE.md](CRITIQUE.md) Claim 2),
but their published ordering is hybrid by design — single-line steps between pair representatives, six-line steps
within each pair — and that theorem does not exclude it ([TR-8](../reports/TR8_REORDERING_REVISITED.md); Codex final review, F03-002#3). They are an early case
of the idea that drives this project's methodology: evaluating the King Wen sequence against an explicitly
constructed alternative rather than by inspection alone ([McKenna & McKenna](#mckenna-mckenna1975) report an earlier comparison with random pair-constrained sequences). (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)

## Textual scholarship (reference)
**Kunst, Richard A.** *The Original "Yijing": A Text, Phonetic Transcription, Translation, and Indexes,
with Sample Glosses.* Ph.D. dissertation, University of California, Berkeley, 1985. (General textual
scholarship on the received text; relocated from README's reference list 2026-07-03 — not used by any
ROAE code or finding.)

---

## Annotated bibliography (A–Z, APA 7th edition)

Every article, book, and website analyzed by this project, with a brief annotation and an honest
consultation status: **[read]** = read in full first-hand; **[analyzed]** = systematically ingested with
notes; **[secondary]** = known only through another source's discussion; **[pending]** = acquisition in
progress; **[unread]** = obtained, deliberately deprioritized; **[not obtained]**. The thematic sections
above carry the per-finding attribution; this list is the raw inventory.

### Articles, books, and dissertations

<a id="chan2026"></a>
Chan, A. (2026). *Statistical properties of the King Wen sequence: An anti-habituation structure that does
not improve neural network training*. arXiv:2604.09234 (v2, revised 2026-06-25). https://arxiv.org/abs/2604.09234
[doi:10.48550/arXiv.2604.09234](https://doi.org/10.48550/arXiv.2604.09234)
  Monte Carlo statistical analysis of the sequence against 100,000 random permutations; predates ROAE;
  per-finding overlap scoped above. *Version check (2026-08-01, strengthened 2026-08-01): our reading was taken against v1; the
  paper has since been revised to v2 (2026-06-25). **The author's own arXiv version comment states the
  revision "added two figures; corrected author names/titles for two cited references" and
  "code-availability attribution; no changes to results or conclusions."** The v1 and v2 abstracts are
  additionally byte-identical. The overlap analysis therefore stands as written. (An earlier form of this
  note inferred "no result changed" from the identical abstracts alone — a stronger conclusion than that
  evidence supports, since abstracts do not carry body percentiles; the author's statement is the actual
  warrant and is now cited in its place.)*
  [read]

<a id="clarke1987"></a>
Clarke, A. G. (1987). Probability theory applied to the I Ching. *Journal of Chinese Philosophy, 14*(1),
65–72. [doi:10.1163/15406253-01401004](https://doi.org/10.1163/15406253-01401004)
  [analyzed — OUT-OF-SCOPE: divination mechanics, not the ordering. Computes yarrow-stalk vs.
  three-coin line-change probabilities over the 4,096 = 64×64 cast → related-hexagram space and derives a
  hexagram study-prioritization heuristic; never permutes or statistically tests the King Wen sequence, so
  not found to be prior art for any ROAE null-model / ordering result. Appears in the same JCP 14:1 issue
  as Hacker (1987), immediately following it. Cites Gardner (1974, *Scientific American*) for the yarrow
  1/16-yin vs. 3/16-yang per-line change probabilities — divination content from the same Jan-1974
  column cited in full at [Gardner (1974)](#gardner1974); Clarke builds on its divination-probability
  content, ROAE leans on its ordering-problem statement. Background only.]

<a id="cook2006"></a>
Cook, R. S. (2006). *Classical Chinese combinatorics: Derivation of the Book of Changes hexagram sequence*
(STEDT Monograph Series No. 5). University of California, Berkeley.
  The most extensive modern derivation system; source of several measured rules (final-pair anchor, level
  coverage) and elaborator of the Schulz gender rule. [analyzed]

<a id="davis1987"></a>
Davis, S. [= Dai Sike 戴思客] (1987 [or 1995 — see note]). *Jiegou yu lishi: Lüetan Zhongguo gujingwen
de zucheng wenti* 結構與歷史：略談中國古經文的組成問題 [Structure and history: Remarks on the problems
in the composition of ancient Chinese classical texts]. Taipei: Wenshizhe (The Liberal Arts Press).
81 pp., bilingual (English text pp. 29–81); ISBN 957-547-951-3.
  Dating conflict we cannot yet resolve: Hacker, Moore & Patsco (2002, entry A:109) date it 1987;
  the memorial bibliography in *Sino-Platonic Papers* 359 (von Falkenhausen, 2024) dates it 1995.
  Either way it predates the 1998 *Oracle* article: per the H/M/P annotation it already contains the
  #7–#16 block-symmetry observation (measured at population scale in
  [TR-10](../reports/TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md)) and Davis's position that the received
  order cannot be described by a mathematical formula. The block-symmetry observation itself is older
  still: SPP 359 identifies Dai Sike 戴思客 as Davis's own Chinese name, under which he published
  "Cong jiegouguan zhankan Yijing daxiaogua" 從結構觀點看易經大小卦, *Ehu yuekan* 43: 33–35 (1979 per
  SPP 359; Davis's own 2012 footnote dates it 1978) — the article Davis (2012, p. 87 n32) cites for
  the 7–16 symmetry. Not prior art for any ROAE constraint; origin-dating for the Davis structural
  program only. Corrections welcome — primary texts not obtained. [secondary]

<a id="davis1998"></a>
Davis, S. (1998). Operating the Yijing apparatus: A compositional analysis. *The Oracle: The Journal of
Yijing Studies, 2*(7). [not obtained]

<a id="davis2012"></a>
Davis, S. (2012). *The classic of changes in cultural context: A textual archaeology of the Yi jing*.
Cambria Press.
  Window-symmetry claims; the flagship compositional-unit rule measures population-typical (×7;
  figure predates the purchase). Audited first-hand 2026-07-04 (26-claim structural audit of the
  purchased e-book) and measured at population scale the same day in
  [TR-10](../reports/TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md): nine pre-registered composites — five
  null, one Bonferroni-notable (the #43–50 trigram array), three data-like; nothing
  promotes. One uniqueness claim (p. 257 n.2, fewest-derivatives status of #63/64) is refuted with
  a concrete counterexample (#51/52), his worked examples confirmed; a second candidate refutation
  (p. 114) was withdrawn under our own hostile review — that claim survives its fairest reading
  (TR-10 §4). One further claim of his — the big/little named-hexagram size pattern (pp. 94–96: the
  six "big"/"small"-named hexagrams #9/#14/#26/#28/#34/#62 sited small–big–big–big–big–small by
  pair-slot, which King Wen satisfies) — was conditionally frozen as a follow-up candidate and then
  **declined without measurement on 2026-07-11** by a project scope decision: it would take hexagram
  *names* (a tradition/translation-dependent semantic attribute) rather than bit structure as input,
  its target template is itself read off King Wen, and TR-10 §5(c) had already placed names "outside
  this instrument." The observation remains Davis's, credited here; the decline is ours and is not a
  verdict on it. The follow-up family's Bonferroni denominator stays frozen at /12, fixed before the
  decision so the decline cannot weaken the correction (see [HISTORY.md](HISTORY.md), 2026-07-11).
  A second wave (complete design — functionals, KW values, gates, /12 denominator — fixed in the
  **public** commit `09e2107`, 2026-07-11, before the public results; a private freeze-timestamp exists as
  non-load-bearing provenance only, see TR-10 §3b; measured 2026-07-11) closed the audit
  queue: the coordinated rotation-quartet configuration behind his surviving p. 114 claim measures
  population-common (~88% of valid orderings contain one at his own compactness — NULL; the in-KW
  uniqueness stands), and the wind-trigram slot count lands mildly above expectation (NULL); an
  analytic power note at the same landing shows the declined named-size test could never have
  attained p below 1/15 under the pair-exchangeable null
  ([TR-10 §3b](../reports/TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md)). [read]

<a id="drasny2007"></a>
Drasny, J. (c. 2007). *The regular grouping of the hexagrams before the Yi jing* [Paper]; *The Yi-globe:
The image of the cosmos in the Yijing* [Book].
  Early-Predecessor theory with four "alien" pairs as anomaly loci; also author of a critical review of
  Cook (2006). His book's ch. IV "Rule of Ten" (presented there as a previously unreported
  regularity — his claim, recorded as his) — the eight trigram-defined functional groups occupy
  decade-arithmetic "rooms" of the King Wen table, with ten deviant pairs — was operationalized
  and measured (D-B1; measured 2026-07-11, landed 2026-07-12): the observation is true and
  verified (his Table 4.1 group classifier reproduces 64/64 from pure bit predicates, with his G1 and G2 merged into one class as the conformity score needs,
  two-language `--db1-verify` gate;
  KW conformity X = 22/32 with his ten deviant pairs exact), but each "room" is verifiably a
  maximum-coverage decade window for its own group's King Wen positions plus a residue (room c ties another window) (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37C-J), so the
  count is a fitted description scored against its own source — classified data-like, no p-value
  attached, no design inference ([TR-10 §3b](../reports/TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md);
  process record in [CRITIQUE.md](CRITIQUE.md)). Unrelated to Davis 2012's separately-named
  "rule of ten" (p. 126). Paper [analyzed, via mirror]; book [read].

<a id="ge2026"></a>
Ge, Z. (2026). The cycle structure of the King Wen permutation: A group-theoretic analysis of two classical
hexagram orderings (v1.0). Zenodo. [doi:10.5281/zenodo.19143997](https://doi.org/10.5281/zenodo.19143997)
(CC BY 4.0; code MIT). Published 2026-03-21.
  Related quantitative analysis — **not prior art for any ROAE constraint or count.** Ge treats the (much
  later) Shao Yong binary → King Wen map as an element of S₆₄ and reports its cycle type **(52, 10, 2)**,
  order 260, zero fixed points — a descriptive, post-hoc permutation statistic of the same sequence, not a
  generative rule, constraint, or enumeration. That cycle-decomposition result is Ge's own contribution:
  ROAE never claimed it (our C2 tooling reproduces it, but we make no priority claim on it, and Ge reports
  finding no prior instance in the literature surveyed). Where Ge and ROAE numerically coincide is only in
  trivially-reproducible descriptive statistics of the fixed sequence — mean adjacent Hamming 3.349 over the
  63 transitions (ROAE's exact multiset `{1:2, 2:20, 3:13, 4:19, 6:9}`, mean 211/63 ≈ 3.3492) and the ~3:1
  even:odd step ratio — and **neither is novel to ROAE or Ge**: ROAE credits the mean-Hamming-vs-random
  observation to [Chan (2026)](#chan2026) and the even:odd ratio to [McKenna 1975](#mckenna-mckenna1975) /
  [Cook 2006](#cook2006) as prior art. So this is not a ROAE-vs-Ge concurrent discovery; it is an independent
  third computation of shared, well-trodden statistics — which we welcome as an external cross-check that our
  C2 encoding reproduces Ge's numbers byte-for-byte (verified 2026-07-09, including Ge's exact permutation
  array). Corrections invited. [analyzed; timing + independent-computation framing added]

<a id="hacker1982"></a>
Hacker, E. A. (1982). Temperature and the assignment of the hexagrams of the I-Ching to the calendar.
*Journal of Chinese Philosophy, 9*(4), 395–400. [doi:10.1163/15406253-00904002](https://doi.org/10.1163/15406253-00904002)
  [analyzed — OUT-OF-SCOPE: guaqi calendar/temperature assignment (monthly yang-line counts
  correlate ~.96 with temperature records), not the King Wen 64-order; no C1–C5. Background only.]

<a id="hacker1983"></a>
Hacker, E. A. (1983). A note on formal properties of the later heaven sequence. *Journal of Chinese
Philosophy, 10*(2), 169–171. [doi:10.1163/15406253-01002004](https://doi.org/10.1163/15406253-01002004)
  [analyzed — OUT-OF-SCOPE: the **8-trigram** Later Heaven (bagua) arrangement (a magic-square
  generative recipe for the trigram circle), a different object from ROAE's 64-hexagram order. Background only.]

<a id="hacker1987"></a>
Hacker, E. A. (1987). Order in the textual sequence of the hexagrams of the I Ching. *Journal of Chinese
Philosophy, 14*(1), 59–64. [doi:10.1163/15406253-01401003](https://doi.org/10.1163/15406253-01401003)
  Argues that the textual sequence has formal properties that make a random origin unlikely, building on the binary square of [Olsvanger (1948)](#olsvanger1948). Not the earliest Western formal treatment of the order: Olsvanger 1948, van der Blij 1967, Gardner 1974 and McKenna & McKenna 1975 precede it. [analyzed] (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)
  *Erratum (reader's note, 2026-07-07):* in Fig. 2 (p. 61) the cell for hexagram 41 (Olsvanger square,
  row 6, rightmost) is misprinted <mark>**39**</mark>; the correct value is <mark>**49**</mark> (hexagram 41 written bottom-line-
  first is 110001 = 49). Confirmed three ways: direct computation; 63 of the 64 cells match; and
  Hacker's own Fig. 4 (p. 63) prints 49 at that same cell, which the Fig. 2 → Fig. 4 transformation
  leaves unchanged. A minor typographical error introduced in Hacker's reproduction: the primary source
  (Olsvanger, *Fû-Hsî: The Sage of Ancient China*, Massadah, Jerusalem, 1948, p. 10) prints **49**
  correctly and consistently across all three copies of the square, so the error is Hacker's typesetting,
  not inherited from the source. (Hacker cites Olsvanger as 1984; the original is 1948 — 1984 is a reprint.)

<a id="hacker-moore2002"></a>
Hacker, E. A., Moore, S., & Patsco, L. (2002). *I Ching: An annotated bibliography*. Routledge. [analyzed]

<a id="hershock1991"></a>
Hershock, P. D. (1991). The structure of change in the I Ching. *Journal of Chinese Philosophy, 18*(3),
257–285. [doi:10.1111/j.1540-6253.1991.tb00449.x](https://doi.org/10.1111/j.1540-6253.1991.tb00449.x)
  The only published reply to [McKenna & Mair (1979)](#mckenna-mair1979) we have located: a philosophical
  critique of their Gray-code reordering (an external principle imposed on the hexagram system; a rigid
  opposition/contingency alternation), which nonetheless shares their premise that the received pair
  sequence is globally random — the premise TR-8 measures — and answers with a third reordering, a
  circular mandala built from the complement, reverse, trigram-swap, and nuclear operations. Its
  "families of derivation" appendix is a correct orbit decomposition of the 64 hexagrams under the group
  generated by complement, reverse, and trigram swap (14 orbits; checked against ROAE's tables 2026-07-10, zero
  errors; `python3 verify.py --check-classical-groups` reproduces the orbit count and size profile,
  `THREE_GENERATOR_ORBITS=14`, not the comparison with the appendix itself — Codex final review, F01-008#6). Contains no transition statistics or constraint analysis of the King Wen
  order itself; reception history for TR-8, not prior art for any ROAE constraint or result (corrections
  invited). [analyzed]

<a id="huang2000"></a>
Huang, A. (2000). *The numerology of the I Ching: A sourcebook of symbols, structures, and traditional
wisdom*. Inner Traditions. [Open Library](https://openlibrary.org/works/OL8444700W)
  Independent 18:18-aware "hidden balance" reasoning, rejected by Hacker & Moore (2003) as special
  pleading. [secondary]

<a id="kunst1985"></a>
Kunst, R. A. (1985). *The original "Yijing": A text, phonetic transcription, translation, and indexes,
with sample glosses* [Doctoral dissertation, University of California, Berkeley].
  Textual scholarship; not used by any ROAE code or finding. [not consulted]

<a id="li2008"></a>
Li, S. 李尚信 (2008). *Guaxu yu jiegua lilu* 卦序与解卦理路 [The hexagram sequence and the logic of
hexagram interpretation]. Bashu Shushe. (228 pp.)
  Book-length study of the received sequence's arrangement logic, working from the 36-unit
  consolidated view. Third-party citations: Davis (2012, p. 119 n19) credits Li
  for the pair-unit trisection at units 13/25 (the same object as our R-S1 measurement — any published
  R-S1 result credits Li alongside Schulz); Schulz (2018, fn. 42) cites him alongside Zhu Yuansheng
  (13th c.) on the first recognition of the parity-rule exception; Shaughnessy (2022, p. 50) cites him
  as arguing the received sequence's antiquity. **Status updated 2026-07-30: acquired and now
  load-bearing** — the book is the source of the six-principle constraint exegesis tracked in the
  project's private acquisition notes, and its first-hand pass grounds the corrected 18:18 attribution
  (Zhang Xingcheng 张行成 + Zhu Xi 朱熹, superseding the unsupported Zheng Qiao credit — see
  [§18:18](#hacker-moore2003) above). [analyzed]

<a id="lishangxin2008a"></a>
- **Li Shangxin 李尚信** (2008a). "Lun jin, bo ben «Zhouyi» guaxu de xianhou wenti"
  〈论今、帛本《周易》卦序的先后问题〉 [On the chronological priority of the received and silk-manuscript
  *Zhouyi* hexagram sequences]. *Zhexue yanjiu* 哲学研究 2008(6): 25–32. The journal form of his 2007
  dissertation's ch. 4 §3 ([#li2007](#li2007)) and of [#li2008](#li2008) pp. 107–123, near-verbatim.
  Separates two questions: which of the received and Mawangdui orders is earlier (left 「悬而未决」,
  after rejecting both camps' arguments — 于豪亮's simple-is-earlier, [刘大钧](#liudajun1985)'s four shared positions
  乾/恒/巽/中孚, 李学勤's regular-is-later, 韩仲民's doubling-is-late), and which was the classic's original
  order (the received one, by inference from paired 卦爻辞 such as 泰/否 and 损六五/益六二, and from the
  silk 《易传》 following the received order). Restates in a peer-reviewed venue the determination claim
  quoted at #li2007 (「正是这套意义系统与排卦原则确定了今本卦序各卦的排列位置」, p. 28). Reads figures 25–28 of the
  36-figure 错综图 — 夬姤/萃升/困井/革鼎, KW 43–50 — as 兑 over 乾/坤/坎/离 (pp. 30–31), a description of the block whose right edge C7
  pins, the same status as [沈有鼎 1936a](#shen1936)'s 次損益者半. **Counts nothing** — no cardinality,
  bound or estimate of any ordering space. (For anyone quoting p. 31: 否's first line is 初六, not 初九.)
  Its priority argument is inference, consistent with the hedge in
  [KING_WEN_PROVENANCE.md](KING_WEN_PROVENANCE.md). [read in full]

<a id="mckenna-mckenna1975"></a>
McKenna, T., & McKenna, D. (1975). *The invisible landscape: Mind, hallucinogens, and the I Ching*.
Seabury Press.
  Earliest published source of the no-5-line-transition observation (C2) and the difference-wave
  construction. [analyzed]

<a id="mckenna-mair1979"></a>
McKenna, S. E., & Mair, V. H. (1979). A reordering of the hexagrams of the I Ching. *Philosophy East and
West, 29*(4), 421–441. [doi:10.2307/1398813](https://doi.org/10.2307/1398813)
  Gray-code replacement proposal; its structural-poverty premise is now measured, and its Gray-code construction **re-scoped, not refuted** (TR-8 v1.16, 2026-08-30: the parity argument does not refute their construction — their ordering is hybrid by design); an early
  test of the sequence against a constructed alternative. [analyzed] (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)

<a id="moore1989"></a>
Moore, S. (1989). *The trigrams of Han: Inner structures of the I Ching*. Aquarian Press. [Open Library](https://openlibrary.org/works/OL2534956W)
  Source of the rising/falling rhythm rule (R-M2) and the pairs-22/23 anomaly discussion. [analyzed]

<a id="moore2005"></a>
Moore, S. (2005). *Structural elements in the King Wen sequence* (Oracle Papers No. 1).
  Source of the pair-positioning parity rule (R-M1) and the corruption/precursor conjecture, materialized
  by SAT in 2026. [analyzed]

<a id="olsvanger1948"></a>
Olsvanger, I. (1948). *Fû-Hsî: The Sage of Ancient China*. Jerusalem: Massadah. (OCLC [29364796](https://search.worldcat.org/oclc/29364796).)
  Earliest source located by us that represents the King Wen hexagrams as binary numbers (p. 7), reading
  the lines from the bottom with the bottom line as the most significant bit — hexagram 41 is 49 in his square
  (see the Hacker erratum above), where ROAE's bottom-line-as-least-significant-bit convention gives 35 (Codex final review, F03-002#2) — and lays the sequence out as an
  8×8 numeric square. Olsvanger himself attributes the 0/1 line-valuation to Leibniz (p. 15), claiming
  novelty only for the binary analysis of the square. His symmetric "magic-group" sum properties (pp. 11–14)
  are arithmetic features of that specific layout, not constraints on the ordering; his pairing rule
  (a hexagram with its reversal, or its complement when self-reversal-invariant, p. 4) is the classical
  pair structure, obtained under free within-pair orientation — the orientation layer is relaxed, not
  resolved. No adjacency (C2), complement-distance (C3), fixed-start (C4), or wrap-around content. We credit
  the binary-representation precedent to Olsvanger 1948 and invite correction on earlier sources.
  [analyzed first-hand]

<a id="radisic2026"></a>
Radisic, A. (2026). *Optimal equivariant matchings on the 6-cube with an application to the King Wen
sequence*. arXiv. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) https://arxiv.org/abs/2601.07175 [doi:10.48550/arXiv.2601.07175](https://doi.org/10.48550/arXiv.2601.07175)
  Lean-verified proof that the C1 pairing is the unique Hamming-cost optimum among comp/rev matchings —
  to our knowledge, the first *variational* (optimality-principle) derivation of any constraint layer
  (see the [uniqueness-conjecture note](#uniqueness-conjecture)). Artifact independently rebuilt + re-verified 2026-07-26; theorem
  also machine-checked in-repo ([lean/HammingOptimalMatching.lean](../lean/HammingOptimalMatching.lean)). [read]

<a id="rutt1996"></a>
Rutt, R. (1996). *Zhouyi: The Book of Changes*. Curzon Press. [Open Library](https://openlibrary.org/works/OL4988348W)
  Bamboo-slat cord-fraying physical corruption mechanism (p. 105), via Hacker & Moore (2003). [secondary]

<a id="schoter1998"></a>
Schöter, A. (1998). Boolean algebra and the Yi Jing. *The Oracle: The Journal of Yijing Studies, 2*(7),
19–34.
  Boolean operations and lattice structure on hexagrams — a functionally complete Boolean algebra
  (complement, OR, AND, XOR) extending the XOR/AND algebra of [Goldenberg (1975)](#goldenberg1975) with
  a complement operator, which Schöter says Goldenberg lacked (Goldenberg has the polar opposite only as the XOR difference 111111); does not address the King Wen ordering. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) [read in full;
  previously analyzed via mirror]

<a id="schulz1982"></a>
Schulz, L. J. (1982). *Lai Chih-te (1525–1604) and the phenomenology of change* [Doctoral dissertation,
Princeton University].
  The study of Lai Zhide; recovers Lai's own 16th-century sequence arguments (36-unit consolidation,
  18:18 count, line-balance symmetry). [analyzed]

<a id="schulz1990-motifs"></a>
Schulz, L. J. (1990). Structural motifs in the arrangement of the 64 gua in the Zhouyi. *Journal of
Chinese Philosophy, 17*(3), 345–358. [doi:10.1163/15406253-01703004](https://doi.org/10.1163/15406253-01703004)
  Three motifs over the consolidated units; motif 2 is the strongest measured discriminator at the time
  of the SAT work (×11,364; later exceeded by S25–28 at ×5×10⁷),
  with exceptions at stations 25/26. First-hand read 2026-07-08 confirms ROAE's attribution + dual-CNF
  encoding are correct: the gender rule (motif 2) originates here, but the other conflict-theorem rules
  (S25–28 trigram, exception co-location) are Schulz 2011/2016 — no internal conflict in this paper. [read]

<a id="schulz2011"></a>
Schulz, L. J. (2011). Structural elements in the Zhou Yijing hexagram sequence. *Journal of Chinese
Philosophy, 38*(4), 639–665. [doi:10.1163/15406253-03804010](https://doi.org/10.1163/15406253-03804010)
  Ten-element taxonomy; first formalization of the "exception-proves-the-rule" design principle at
  stations 25/26. [analyzed]

<a id="schulz2016"></a>
Schulz, L. J. (2016). *Hexagrammatics: Rules and properties in binary sequences*. Zizai. (42 pp.;
ISBN 978-1-365-06531-6 — the 978-1-365 block is Lulu's, consistent with ZiZai being the author's own
imprint, as the 2018 entry below notes.) ⚠ **[CORRECTED 2026-08-29 — this read "(2nd ed.)", which the
held copy contradicts: its own title page states "First Edition: 2016", and a search of Open Library
returns no record for either the ISBN or the title, so no second edition is confirmed to exist. The
edition claim was unsupported and is withdrawn; the year, publisher and content are unchanged. Found
while adjudicating the 夏世华 compilation (Q-356), where the question "is our copy complete?" decided
whether a purchase was justified — the copy IS complete (title page through an annotated bibliography,
last page footer "Hexagrammatics 38" within 42 pages), which is what makes the absence of the
fourth-layer material in it meaningful rather than an artefact of holding an excerpt.]**
  Consolidated rule inventory; names stations 25/26 as the double-exception locus for both of his rules.
  [analyzed]

<a id="schulz2018"></a>
Schulz, L. J. (2018). *N Gua theory: Imaging categorical dynamics inherent in binary structures*.
Atlanta: ZiZai. (55 pp.; ISBN 978-1-387-73732-1. ZiZai appears to be the author's own imprint — it
also carries *Hexagrammatics* — with the PDF circulated via ResearchGate and Academia.edu, which is
how it was obtained.)
  Hamming formalism; Ifa cross-cultural parallel; attributes the parity-exception's first recognition
  to Zhu Yuansheng (13th c.), citing [Li Shangxin (2008)](#li2008). [analyzed]

<a id="schulz-cunningham1990"></a>
Schulz, L. J., & Cunningham, T. J. (1990). The seasonal structure underlying the arrangement of hexagrams
in the Yijing. *Journal of Chinese Philosophy, 17*(3), 289–313. [doi:10.1163/15406253-01703002](https://doi.org/10.1163/15406253-01703002)
(Working-paper version: Federal Reserve Bank of Atlanta Occasional Paper Series, 1988.)
  Prior documenter of C4, and an independent documenter of C1 (verified first-hand, 2026-07-08) — though
  [Goldenberg (1975)](#goldenberg1975) documents C1 fifteen years earlier, making Schulz & Cunningham the
  crisper prior source for C4 and the circular-year framing rather than the earliest C1 documenter: §III
  (p. 296) states the invert-pairing
  rule and its self-inverse exception (the eight palindromic gua paired instead with their polar opposite/
  complement) explicitly, and p. 298 states the qian/kun "pure yang / pure yin" precedence as an "unavoidable
  priority"; it also motivates the circular reading, tying the *zhou/zhounian* ("rounded year") etymology to
  reading the order as an annual cycle (p. 297) — a thematic motivation, not a wrap-around adjacency claim.
  Novelty-humility caveat: C1 and C4's *pair choice* are classical facts the paper reports (from the Xugua/Tuan/Xici
  commentary tradition), not ones it invents — ROAE claims only the conjoint C1–C5 system, its budgeted
  enumeration, and the population-scale measurements, never the pair or start primitives themselves. Its own
  contribution is orthogonal: the guaqi/xiaoxi seasonal framework and a temperature/humidity regression on a
  running line-sum (a descriptive statistical axis); it anticipates none of C2, C3, C5, the ~10^38
  search-space size, the S4 symmetry theorem, or enumeration of the ordering space. ⚠ **[CORRECTED 2026-09-01 — two clauses in this caveat described ROAE's enumeration as having been carried to exhaustion. It has not been: every sub-branch is budget-limited and none is exhausted — see §"What is original to ROAE" item 3 below and [SEARCH_SPACE_SIZE.md](SEARCH_SPACE_SIZE.md). The 2026-08-01 correction that replaced this wording elsewhere swept the originality section and not the per-entry caveats, and the phrase here wrapped a line break, so a flat string search did not reach it.]** [analyzed]

<a id="shaughnessy1996"></a>
Shaughnessy, E. L. (1996). *I Ching: The classic of changes*. Ballantine Books.
  Translation of the Mawangdui manuscript. [read, data]

<a id="shaughnessy2022"></a>
Shaughnessy, E. L. (2022). *The origin and early development of the Zhou Changes*. Brill.
  Authority for the Mawangdui ordering tested by `--null-historical` (p. 50 + Table 11.2;
  adopted 2026-07-05, correcting an erroneous earlier array). [read, data]

<a id="smith2000"></a>
Smith, R. J. (2000). *A brief Western-language bibliography of the Yijing (Classic of Changes)*. Rice
University.
  The bibliography that surfaced the Hacker JCP papers. [analyzed]

<a id="waley1933"></a>
Waley, A. (1933). The Book of Changes. *Bulletin of the Museum of Far Eastern Antiquities, 5*, 121–142.
[unread]

<a id="wilhelm-baynes1967"></a>
Wilhelm, R. (1967). *The I Ching or Book of Changes* (C. F. Baynes, Trans.; 3rd ed.). Princeton
University Press.
  No shipped artifact reproduces this translation
  (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37H-L). [read, no data]

### Classical sources

Yu Fan (164–233, via Li Dingzuo's *Zhouyi jijie*), Zhang Xingcheng 张行成 and Zhu Xi 朱熹 (Song, the
18:18 split, via Li Shangxin 2008 — *corrected 2026-07-30 from a previously listed "Zheng Qiao (~1150)",
which the Li 2008 primary pass does not support*), Hu Yigui (b. 1247, *Yixue qimeng yizhuan*
易學啟蒙翼傳 — his "winged" supplement to Zhu Xi's *Yixue qimeng*) and Kong Yingda (574–648, *Zhouyi zhengyi* — see the
[§C1 entry](#kongyingda)) are
[secondary], known through the modern literature above. Lai Zhide (1525–1604) and Zhu Yuansheng (13th c.) were first
known through Schulz (1982; 2018) and have since been transcribed directly — see the [Lai Zhide](#laizhide) and
[朱元昇](#zhuyuansheng) entries (Codex final review, F03-001#9).

### Websites

<a id="moore-biroco"></a><a id="marshall-biroco"></a>
Marshall, S. J. [pen name Joel Biroco] (n.d.). *Yijing Dao*. biroco.com. https://www.biroco.com/yijing/
  S. J. Marshall's archive (author of *The Mandate of Heaven*, Columbia University Press, 2001) — host of the Moore papers, Schulz (1990), Waley (1933), and others. **NOTE:** Marshall (Joel Biroco) is a *different person* from Steve Moore (1949–2014), who is cited separately for the Moore 1989/2005 rules; the Cook-derivation review hosted at biroco.com/yijing/cook.htm is by J. Drasny. [swept; attribution corrected — the entry previously misattributed the site to "Steve Moore." Legacy anchor `moore-biroco` retained for inbound links.]

<a id="meyer1998"></a>
Meyer, P. (1998). *The King Wen sequence and the first order of differences*. Web document (Serendipity
site; rev. 1998-01-04). The live page is gone (`www.serendipity.li/dna/kws.html`
and `/ft/twz/kws.html` return 404), but the Internet
Archive holds a capture of it at the site's old mirror
address: [archived
1999-01-28](https://web.archive.org/web/19990128203316/http://www.cia.com.au/serendipity/ft/twz/kws.html). (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)

**Meyer's identifiable print contribution** is *The Mathematics of Timewave Zero*, published as an appendix
(pp. 211–220) in Terence McKenna & Dennis McKenna, *[The Invisible Landscape](#mckenna-mckenna1975)*,
**2nd (revised) edition, HarperSanFrancisco/HarperCollins, 1993** — print-published and permanently citable,
unlike the web document, which survives only as an archived capture. (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) That appendix is the timewave *construction*, not the first-order-of-difference
observations themselves.

**Attribution correction (2026-08-01).** An earlier version of this note (added 2026-08-01) cited two
properties — that the first order of difference "within pairs … is always found to be an even number", and
that there are "sixteen instances of an odd integer occurring out of a possible sixty-four" — as retrievable
evidence for *Meyer's* prior art. **That was wrong on attribution.** Both sentences occur on a page authored
by **Terence McKenna** (fractal-timewave.com, "Derivation of the Timewave from the King Wen Sequence"), and
this repository already credits the second one to **McKenna & McKenna (1975)** in three other places
(the entry above, [MCKENNA.md](MCKENNA.md), [SPECIFICATION.md](SPECIFICATION.md) §"Theorem (Wrap-around parity is odd)").
Using a McKenna sentence to establish Meyer's priority was circular, and it is withdrawn. The two properties
are credited to McKenna & McKenna, as they already were.

*What remains attributable to Meyer, honestly stated:* the 1998 web document,
read in the archived capture above; (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E) and the 1993 timewave-mathematics appendix. **No ROAE novelty claim rests
on the Meyer entry** — the corresponding priority belongs to McKenna & McKenna 1975 and is credited there.
  Publishes the complete cyclic line-change
  sequence of the King Wen order (Hamming
  distances including the wraparound term)
  with an explicit XOR-and-popcount
  formalization — prior art for the
  transition multiset AS DATA (C5's axis)
  and for the cyclic reading's difference
  data. The absence of distance-5 is
  visible in his published list but
  unremarked; the no-5 property as a stated
  claim remains McKenna & McKenna (1975).
  **Content read first-hand in the archived
  capture.** [analyzed] (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)

<a id="vandenberghe1999"></a>
Van den Berghe, D. (c. 1999–2002). *The explanation of King Wen's order of the 64 hexagrams*. Web
document (icrea site, Belgium; later fourpillars.net). [Archived](https://web.archive.org/web/2002/http://www.ping.be/icrea/explan.html); live PDF: https://fourpillars.net/pdf/kingwen.pdf (with a 2005 sequel, https://fourpillars.net/pdf/ic_landscape.pdf)
  States the pair structure as a two-rule system — inverse pairing, with complement pairing for the
  eight self-symmetric hexagrams — matching C1's modern formulation; also notes the four pairs where
  inverse equals complement and several special-pair placement observations, within an informal
  seasonal/landscape reconstruction. Modern web prior art for C1's formulation (classical priority
  remains Yu Fan, 3rd c.). Found via the zhouyi.com bibliography review, 2026-07-04. [analyzed]
  **Source and sole author of the nuclear orientation rule** (kingwen.pdf p. 11, Appendix 2): a
  nuclear-hexagram decision procedure predicting which member of each pair comes first, which he
  reported King Wen follows in 29 of the 30 pairs it addresses, with one declared exception (hexagram
  pair 3/4). Our measurement (TR-1 §7, 2026-07-05; scope corrected 2026-07-26) confirms his 29/30
  exactly and sharpens it: 29 is
  the maximum of the 1,720,320-vector **C4-oriented** orientation fiber of King Wen's pair sequence —
  the vectors keeping the received (63, 0) opening, whose orientation is definitional rather than
  classically attested (narrowed 2026-09-01; §C4 above) — (12 vectors
  attain it; exact P(X ≥ 29) = 6.9754×10⁻⁶ one-sided, 1.3951×10⁻⁵ two-sided), where 30/30 is
  unattainable — **an exception is forced given the received opening orientation** ⚠ *(corrected 2026-09-07: what is measured is that NO fiber vector orients all 30 pairs — `reports/evidence/f5/f5_modec_fiber.out` records `X >= 30: 0`, against 12 vectors at X = 29. So an exception is forced. Which pair carries it is not: across those 12 vectors the single miss falls at six different pairs, and only 2 of the 12 miss at his #3/4. The earlier wording made a general result sound like a vindication of his specific choice.)*, making
  the rule perfect up to impossibility rather than "almost perfect". On the pair-only-C4 fiber
  (2,703,360 vectors, both openings; re-checked 2026-07-26) exactly 2 vectors attain 30/30, both
  opening (0, 63) — the minimal one reverses precisely the opening pair and his own exception pair
  3/4 — so, for King Wen's pair order, the exception traces to the classical opening, not to pair geometry alone (another pair order scores 30/30 under the same opening) (scoped; [CORRECTIONS](CORRECTIONS.md) CX-37C-C)
  (fiber-wide P(X ≥ 29) = 1.1097×10⁻⁵ one-sided). The rule was derived from King Wen, so this is exact
  population atypicality of his description, not independent confirmation; see TR-1 §7 for the full scoping.
  His broader reconstruction also audits cleanly: 17 of 19 checkable claim-groups verify exactly,
  and his two self-declared exceptions sit precisely where computation finds the misfits. The finding
  is his; the operationalization, exact enumeration, and population placement are ROAE's. He also notes (kingwen.pdf p. 2) that the four elementary pairs run "from completely unmixed hexagrams (1/2 pair) to perfectly mixed hexagrams (63/64 pair)". How often the 63/64 pair closes a rule-satisfying ordering is counted in [TR-12 §12.10](../reports/TR12_QUERY_PROGRAM.md) (0.0741 exact under C1–C7 with C3 dropped; added 2026-10-27, Q-1028); the closing-pair rule itself is Cook's final-pair anchor ([Cook 2006](#cook2006)).

<a id="drasny-yiglobe"></a>
Drasny, J. (n.d.). *The Yi-globe*. i-ching.hu. https://www.i-ching.hu/ (unreachable as of 2026-07-04; [archived copy](https://web.archive.org/web/2024/https://www.i-ching.hu/))
  HTTP-only, partially blocked; core paper recovered via mirror. [partial]

<a id="schoter-yijingalgebra"></a>
Schöter, A. (n.d.). *Yijing algebra*. yijing.co.uk. https://www.yijing.co.uk/ (unreachable as of 2026-07-04; [archived copy](https://web.archive.org/web/2024/https://www.yijing.co.uk/))
  HTTP-only, partially blocked; 1998 paper via mirror; three later papers paywalled. [partial]

<a id="hacker-moore-zhouyi"></a>
Hacker, E. A., Moore, S., & Patsco, L. (n.d.). *Zhouyi.com* [Archived website]. Internet Archive.
  Blocked to our tooling; primarily a link aggregator. [not reached]

Wikipedia and OEIS entries used for reader orientation and the binary encoding are listed in
[README.md](../README.md) §References. [read]

---

*Revision 2026-07-04 (primary-evidence sweep): the d3 100T record count cited in this document was corrected 3,432,399,298 → 3,432,399,297 — a 2026-05-30 doc-pass "correction" divided the file size by 32 without subtracting the 32-byte header; the sha256 anchor `915abf30…` is unaffected. See [CANONICAL_HASHES.md](CANONICAL_HASHES.md) §d3 100T.*

*Revision 2026-07-22 (C3 scope-consistency sweep): the 3.9th-percentile figure's scope label was corrected from "C1-satisfying orderings" to **C1+C2+C4+C5** (every constraint except C3 itself — the measured solve.py differential population). The project's own C1-scope figures — C3|C1 = 6.42% (`solve.c --null-pair-constrained`) and the exact 8.106% at C1&C4 (`verify.py --check-null-g`) — rule out the C1-only label. The novelty claims themselves are unchanged; the value 776 and all counts are unchanged.*

*Revision 2026-08-01 (lens sweep — C3 percentile flag): the 3.9th-percentile complement-distance figure is **flagged and withdrawn from citation**. It is a statistic of the 13,296-ordering `solve.py` differential slice, whose stated range [11.75, 14.5] cannot be the range of C1+C2+C4+C5 — the strictly smaller C1–C5 canonical contains orderings at cd = 6.125 — and the suite's own ledger gives 1.3287×10³⁸ / 1.097051×10³⁹ ≈ **12%** at that scope. The 2026-07-22 scope correction above fixed the figure's *label*, not the figure. Authoritative statement of the flag, and the measurement that would settle it: [SOLVE.md](SOLVE.md) §Rule 3. No canonical count, sha, or theorem changed.*

*Revision 2026-07-05 (Mawangdui correction): the Mawangdui array was wrong from 2026-04-06 to 2026-07-05; novel-claim #8 is withdrawn and the §Mawangdui erratum added. Authority: Shaughnessy 2022, Table 11.2; discovery credit: the Shaughnessy-2022 literature-audit cross-check.*

*Revision 2026-07-30 (novelty-gate review, manifest M1): added the §"The (Z/2)⁶ hexagram algebra and hexagram-level group actions —
priority ceded" section with entries for Ouyang Weicheng (1990, 1992 — incl. his 1987 denial and its
1990 reversal), Zhang Qingyu (1994 tally / 1998 orbit / 2000 name), Suenaga (2012), and Luo Jianjin
(2015 — poser of the enumeration question this suite answers); added #kongyingda (the classical C1
formulation, previously uncited repo-wide), #curie1894 + #smidt2021 (closing the lean/ ceiling
hedge's dangling pointer), the #barrett2019 anchor, §C4/§C5 stubs + #xugua, and the prior-negatives
appendix to the uniqueness-conjecture note. **Corrected the 18:18 split's classical credit: Zhang
Xingcheng 张行成 + Zhu Xi 朱熹 (per the Li 2008 first-hand pass), replacing an unsupported Zheng Qiao
attribution (both occurrences); li2008 status refreshed to acquired/load-bearing.** No ROAE result
changed; all edits are attribution/citation hygiene.*

*Revision 2026-07-12 (Davis wave 2 + Drasny D-B1): davis2012 annotation extended with the wave-2
measurement outcomes (both null; TR-10 §3b) and the C-D5 power note; drasny2007 annotation extended
with the D-B1 Rule-of-Ten fitted-description classification (verified true, X = 22; data-like, no
p-value attached). No other entry touched.*

<a id="goldenberg1975"></a>
## Goldenberg, Daniel S. (1975)
"The Algebra of the I Ching and Its Philosophical Implications." *Journal of Chinese Philosophy* 2
(March 1975): 149–79. [doi:10.1163/15406253-00202003](https://doi.org/10.1163/15406253-00202003) The earliest algebraic formalization of the hexagram set known to this
project: line symbols as GF(2), hexagrams as the mod-2 ring (= GF(2)⁶), the inversion automorphism,
and the "mediating hexagram" (XOR difference) of any pair — set-level prior art for the vector-space
framing used throughout this repository, distinct from our ordering-level constraint results
([SYMMETRY_SEARCH.md](SYMMETRY_SEARCH.md) §Related work). Located via Hacker, Moore & Patsco (2002),
entry B:154; read in full 2026-07-11 — official interlibrary-loan scan; all
repo-encoded claims (G-T1–T4, T7, incl. the KW5↔KW63-via-KW7 worked example, p. 170) verified against
the primary text.
[Schöter (1998)](#schoter1998) independently corroborates this lineage first-hand: he credits
Goldenberg's ⊕ (XOR) and ⊗ (AND) as the direct parallels of his own bit-wise operators, reports that the
bulk of his own work predated his awareness of Goldenberg, and notes his divinatory change operator
matches Goldenberg's Theorem 7 — Schöter's addition, by his own account, being the complement operator (in Goldenberg the polar opposite appears only as the XOR difference 111111, Lemma 2b). (corrected; [CORRECTIONS](CORRECTIONS.md) CX-37L-E)
The primary text also documents C1 explicitly: the King Wen mirror-pairing with complement fallback for
the eight symmetric hexagrams (p. 157) and their KW placement {1, 2, 27, 28, 29, 30, 61, 62} (pp. 165–66)
— the earliest explicit statement of C1 in the modern formal literature known to this project, predating
[Schulz & Cunningham (1990)](#schulz-cunningham1990) by fifteen years. Both are post-classical documenters
of a classical fact (the fandui/pangtong pairing, credited via [Nielsen (2003)](#nielsen2003)/Yu Fan);
Goldenberg documents, does not invent, and ROAE never claimed C1 as novel. His Lemma 3 / Table VI prefigure
[SPECIFICATION.md](SPECIFICATION.md)'s XOR-universality theorem at the set level. Caution when quoting his
Fu Hsi numerals: Fig. 2's numbering polarity is inverted relative to his own in-text yang=1 convention, and
the "60" on p. 166 is a misprint for 63.

<a id="nielsen2003"></a>
## Nielsen, Bent (2003)
*A Companion to Yi jing Numerology and Cosmology.* RoutledgeCurzon. [Open Library](https://openlibrary.org/works/OL4004550W) Encyclopedic reference for the
Han-through-Song numerological systems; used here as the authoritative source for classical-sequence
definitions. Three specific debts: (1) his Jing Fang eight-palace table (after Hui Dong) verified our
corpus-gate generator cell-for-cell (all 64), grounding TR-1 §7's Jing Fang control; (2) his <a id="wudeng"></a>Wu Deng
(1249–1333) entry — "Wu Deng" is Nielsen's own romanization (verified against his p. 132 JING GUA
entry and his biographical entry, 2026-07-26), retained repo-wide for fidelity to the cited source;
the scholar is 吳澄, author of the *Yi zuan yan* 易纂言, universally romanized **Wu Cheng** in other
scholarship (澄 has a rare secondary reading *dèng*) — records a "warp/weft" structural skeleton of
the received order — 16 hexagrams with
upper trigram equal to the lower or its complement, at pair-slots {1,6,15,16,21,26,29,32} — a
13th-century strict extension of what we credited to Van den Berghe as V-1; (3) his Lai Zhide (~1600)
entry shows the arrangement idea we credited as VdB-4 has a Ming-dynasty precedent. Where our reports
credit modern authors for structural observations, these classical precedents take priority; the
modern authors' contribution is independent rediscovery and, in VdB's case, quantification.

*Verification pointer:* the machine-checkable claims from both book audits — [Wu Deng](#wudeng)'s warp/weft
skeleton, [Lai Zhide](#laizhide)'s endpoint feeders, the Jing Fang eight-palace table, [Yu Fan](#yufan)'s fandui/pangtong
pair structure (all via Nielsen 2003), and Goldenberg's (1975) theorems T1–T4 + T7 — are
programmatically verified against the King Wen sequence by [`solve.py --books-verify`](SOLVE_C_CLI.md#--books-verify-solvepy-only)
(14 claims, one PASS/FAIL line each with expected + computed values; all 14 PASS as of 2026-07-05).

## Yin Jiangcheng 尹江铖 (2023)

<a id="yinjiangcheng2023"></a>
- **Yin Jiangcheng 尹江铖** (2023). "Pan Yuting jinben guaxu shijie: gangling, luoji yu sixiang"
  〈潘雨廷今本卦序释解：纲领、逻辑与思想〉 [Pan Yuting's reading of the received hexagram order: outline, logic and
  thought]. *Zongjiaoxue yanjiu* 宗教学研究 2023(2): 224–230. An exposition of 潘雨廷's account of the received
  order. Reports 张行成 Zhang Xingcheng's 「乾坤十六卦」 (《易通变》, 12th c.) as the eight self-reverse hexagrams plus
  the eight whose reversal equals their complement — as a set, the same sixteen that [Ouyang 1993](#ouyang1993)
  treats as an order-16 subgroup (recomputed here, all 16). The set is Zhang's; the subgroup and coset reading is
  Ouyang's. We have not read Zhang's text. Cited for that credit in LITERATURE_RULES_POPULATION_TESTS.md
  §"Addendum (2026-10-09)" (CX-331). **Counts nothing about orderings.** [read in full]

## Encyclopedic & reference links (Wikipedia, OEIS)

*Mirrored from the [README](../README.md) so this file is a single source of references. Reader
orientation only — not primary scholarly sources; the primary literature is cited in full above.*

- [King Wen sequence](https://en.wikipedia.org/wiki/King_Wen_sequence) — Wikipedia
- [King Wen of Zhou](https://en.wikipedia.org/wiki/King_Wen_of_Zhou) — Wikipedia (traditional attribution ~1000 BCE; modern scholarship divided on exact origin/dating)
- [OEIS A102241](https://oeis.org/A102241) — binary encoding of King Wen hexagrams
- [Bagua (eight trigrams)](https://en.wikipedia.org/wiki/Bagua) — Wikipedia (trigram names and associations)
- [Hexagram (I Ching)](https://en.wikipedia.org/wiki/Hexagram_(I_Ching)) — Wikipedia (hexagram structure, nuclear trigrams)
- [I Ching divination](https://en.wikipedia.org/wiki/I_Ching_divination) — Wikipedia (three-coin method, simulated by `roae.py --cast`)
- [Shao Yong](https://en.wikipedia.org/wiki/Shao_Yong) — Wikipedia (Fu Xi binary ordering)
- [Mawangdui Silk Texts](https://en.wikipedia.org/wiki/Mawangdui_Silk_Texts) — Wikipedia (background; the ordering array follows Shaughnessy 2022, tested by `solve.c --null-historical`)
- [Jing Fang](https://en.wikipedia.org/wiki/Jing_Fang) — Wikipedia (Eight Palaces ordering, also tested by `solve.c --null-historical`)
- [Terence McKenna: Novelty theory and Timewave Zero](https://en.wikipedia.org/wiki/Terence_McKenna#Novelty_theory_and_Timewave_Zero) — Wikipedia (see [MCKENNA.md](MCKENNA.md); full scholarly citation above)

## Multiple testing under dependence — the observable roster (added 2026-11-13)

*Appended at the end of this file so that no earlier line moves. The Benjamini–Hochberg entry it accompanies is under [Benjamini and Hochberg (1995)](#benjamini-hochberg1995).*

<a id="benjamini-yekutieli2001"></a>
- **Benjamini, Yoav and Yekutieli, Daniel** (2001). "The control of the false discovery rate in multiple testing under dependency." *Annals of Statistics* 29(4): 1165–1188. [doi:10.1214/aos/1013699998](https://doi.org/10.1214/aos/1013699998) The step-up procedure valid under arbitrary dependence (the BH line divided by Σ1/i), quoted beside every Benjamini–Hochberg reading at the roster total n = 1,452 ([METHODS.md](../reports/METHODS.md) §"Correction-family disclosure"; [TR-8](../reports/TR8_REORDERING_REVISITED.md), [TR-10](../reports/TR10_TEXTUAL_ARCHAEOLOGY_MEASURED.md)).

## Divisibility of counts, and the Z_4 coordinates — the Q-735 note (added 2026-11-13)

*Appended at the end of this file so that no earlier line moves. Cited by [reports/evidence/q735_two_adic/README.md](../reports/evidence/q735_two_adic/README.md) (the n=31 2-adic divisibility note); filed here rather than under "Combinatorial identities" above.*

- **Hammons, A. R., Kumar, P. V., Calderbank, A. R., Sloane, N. J. A. and Solé, P.** (1994). "The Z4-linearity of Kerdock, Preparata, Goethals, and related codes." *IEEE Transactions on Information Theory* 40(2): 301–319. [doi:10.1109/18.312154](https://doi.org/10.1109/18.312154) The Gray map Z_4 → F_2^2 (0→00, 1→01, 2→11, 3→10), an isometry from Lee to Hamming distance. The Z_4^3 coordinates of the Q-735 2-adic proof (added 2026-11-13; [reports/evidence/q735_two_adic/README.md](../reports/evidence/q735_two_adic/README.md)) are this map applied to each line pair.
- **MacWilliams, F. J. and Sloane, N. J. A.** (1977). *The Theory of Error-Correcting Codes*. North-Holland, ch. 5 (Krawtchouk polynomials and the MacWilliams identity). Character orthogonality on F_2^n and the Krawtchouk polynomials, the standard tools for counting walks on the hypercube by step distance: what Steps 2–3 of the Q-735 proof use (added 2026-11-13).
- **Pachter, L.** (1997). "Combinatorial approaches and conjectures for 2-divisibility problems concerning domino tilings of polyominoes." *Electronic Journal of Combinatorics* 4, #R29. [doi:10.37236/1314](https://doi.org/10.37236/1314) A combinatorial proof that the number of domino tilings of the 2n×2n square is 2^n times an odd square. Cited (added 2026-11-13) as an example, in another setting, of a count divisible by more powers of 2 than its obvious symmetry accounts for.
- **Cohn, H.** (1999). "2-adic behavior of numbers of domino tilings." *Electronic Journal of Combinatorics* 6, #R14. [doi:10.37236/1446](https://doi.org/10.37236/1446) The odd part of the domino-tiling count of the 2n×2n square is 2-adically continuous in n. Cited with Pachter 1997 (added 2026-11-13).
- **McKay, B. D. and Wanless, I. M.** (2005). "On the number of Latin squares." *Annals of Combinatorics* 9: 335–344 (arXiv:0909.2101). [doi:10.1007/s00026-005-0261-7](https://doi.org/10.1007/s00026-005-0261-7) The number of reduced Latin squares is divisible by f!, with f about n/2 (an answer to a question of Alter). Cited with Pachter 1997 and Cohn 1999 (added 2026-11-13).
- **Haanpää, H. and Östergård, P. R. J.** (2014). "Counting Hamiltonian cycles in bipartite graphs." *Mathematics of Computation* 83(286): 979–995. [doi:10.1090/S0025-5718-2013-02741-X](https://doi.org/10.1090/S0025-5718-2013-02741-X) The standard count of the Hamiltonian cycles of the 6-cube Q6. Cited (added 2026-11-13) for context beside the Q-735 note only, as that count; it states no divisibility result, and the constraint system of the Q-735 note is different.

## Appendix — consultation and revision record (by anchor)

*Appended at the end of this file so that no earlier line moves.* Most entries above end with a bracket that
says how the source was consulted ([read in full], [analyzed], [located] …). Where that bracket, or a short
*(Added …)* note, also gave a date, the date is recorded here instead, one row per note, with the note as it read
before the date was moved. 209 lines of the entries above still carry a full date: some of those dates are part of
the fact (a publication or retrieval date) or of a link address, and the rest are notes not moved out of the entries yet. The git history of this file holds every earlier wording. The kind "read" covers every consultation bracket, whatever it says ([located] included). In the [#ouyang1990](#ouyang1990) record, "…" stands for a pointer to private notes, which is not repeated here.

| anchor | kind | date(s) | record (verbatim, as it stood in the entry) |
|---|---|---|---|
| [#lixueqin2003](#lixueqin2003) | read | 2026-07-28, 2026-09-03, 2026-09-05 | [read in full 2026-07-28, 2026-09-03 and 2026-09-05 from the journal's CNKI text layer, which drops Arabic numerals; 曹玮 2002 and 廖名春 2003 read in full 2026-09-05 from the same kind of layer; quotations follow the journals' simplified-character text] |
| [#mamingzong2023](#mamingzong2023) | read | 2026-09-03 | [ch. 伍 §三 read in full from the extracted text 2026-09-03; the rest of the dissertation not read] |
| [#luojianjin2017](#luojianjin2017) | added | 2026-09-03 | *(Added 2026-09-03.)* |
| [#luojianjin2017](#luojianjin2017) | read | 2026-09-03 | [read: head, definitions, both formula passages, the 选首排列 construction, conclusion and references, from the extracted text 2026-09-03 — keyword windows, not all five pages] |
| [#shiwen1984](#shiwen1984) | read | 2026-10-09 | [read in full 2026-10-09] |
| [#yu1984](#yu1984) | read | 2026-10-09 | [read in full 2026-10-09] |
| [#zhang1984](#zhang1984) | read | 2026-10-09 | [read in full 2026-10-09] |
| [#hanzhongmin1984](#hanzhongmin1984) | read | 2026-10-09 | [read in full 2026-10-09] |
| [#liudajun1985](#liudajun1985) | read | 2026-10-09 | [read in full 2026-10-09] |
| [#zhoulisheng1986](#zhoulisheng1986) | read | 2026-10-09 | [read in full 2026-10-09] |
| [#dinglianghao2024](#dinglianghao2024) | read | 2026-10-09 | [read in full 2026-10-09] |
| [#lizhe2025](#lizhe2025) | read | 2026-10-09 | [read in full 2026-10-09] |
| [#ouyang1990](#ouyang1990) | read | 2026-07 | [analyzed 2026-07; …] |
| [#ouyang1992](#ouyang1992) | read | 2026-07 | [analyzed 2026-07] |
| [#ouyang1993](#ouyang1993) | read | 2026-10-08 | [purchased copy; read in full 2026-10-08; the ch. 4 theorems and the §8.2 position claims re-derived against `verify.py`'s bit operations, with a negative control] |
| [#yuanzuoxing1991](#yuanzuoxing1991) | read | 2026-08, 2026-08-27 | [read in full 2026-08; adjudicated 2026-08-27] |
| [#caohongjun1995](#caohongjun1995) | read | 2026-08, 2026-08-27 | [read in full 2026-08; adjudicated 2026-08-27] |
| [#xingwen1996](#xingwen1996) | read | 2026-08-29 | [located 2026-08-29] |
| [#huangpeirong](#huangpeirong) | read | 2026-08 | [analyzed 2026-08] |
| [#zhang1994](#zhang1994) | read | 2026-07 | [analyzed 2026-07] |
| [#zhang1994](#zhang1994) | read | 2026-09-03 | [2011 paper read in part from the extracted text 2026-09-03 — header, abstract, the tally and 主卦/散卦 passages, the references; not end to end] |
| [#jiaoxun](#jiaoxun) | added | 2026-08-16 | *(Added 2026-08-16.)* |
| [#jiaoxun](#jiaoxun) | read | 2026-08-16 | [analyzed 2026-08-16] |
| [#laizhide](#laizhide) | read | 2026-08-16 | [analyzed 2026-08-16] |
| [#wucheng](#wucheng) | read | 2026-08-16 | [read from two independent transcriptions 2026-08-16] |
| [#yuyan](#yuyan) | read | 2026-08-20, 2026-08-16 | [NOT obtained as a text; the 上下經說 passage held in print via 謝向榮 2005 p. 19 and verified arithmetically 2026-08-20; 周易集說 read once online 2026-08-16, NOT in full; 讀易舉要 卷三–四 known through 李尚信 1999/2000 only] |
| [#cuishu](#cuishu) | read | 2026-08-16 | [read from the print 2026-08-16] |
| [#ma2001](#ma2001) | added | 2026-09-05 | *(Added 2026-09-05.)* |
| [#ma2001](#ma2001) | read | 2026-09-04/05 | [front matter read in full from photographs 2026-09-04/05; plates spot-checked by eye, not measured; the volume's 釋文考釋 NOT read beyond the pages named] |
| [#chenxiejun2001](#chenxiejun2001) | added | 2026-09-05 | *(Added 2026-09-05.)* |
| [#chenxiejun2001](#chenxiejun2001) | read | 2026-09-04 | [序 read in full from photographs 2026-09-04; the 1999–2000 items NOT obtained] |
| [#pu2001](#pu2001) | added | 2026-09-05 | *(Added 2026-09-05.)* |
| [#pu2001](#pu2001) | read | 2026-09-05 | [說明 read in full 2026-09-05; 考釋 p. 220 only; pp. 221–301 NOT read] |
| [#chenpeifen2001](#chenpeifen2001) | added | 2026-09-05 | *(Added 2026-09-05.)* |
| [#chenpeifen2001](#chenpeifen2001) | read | 2026-09-05 | [說明 and pp. 174–176 read in full 2026-09-05; pp. 177–214 NOT read] |
| [#pu2002](#pu2002) | added | 2026-09-05 | *(Added 2026-09-05.)* |
| [#pu2002](#pu2002) | read | 2026-09-05 | [說明 read in full 2026-09-05; 考釋 and 附錄 NOT held] |
| [#pu2003](#pu2003) | read | 2026-08-16 | [analyzed 2026-08-16] |
| [#lishangxin2004](#lishangxin2004) | added | 2026-09-05 | *(Added 2026-09-05.)* |
| [#lishangxin2004](#lishangxin2004) | read | 2026-08-20, 2026-09-03 | [read in full from 400 dpi page images 2026-08-20; thesis re-verified against the extracted text 2026-09-03] |
| [#jiangguanghui2004](#jiangguanghui2004) | read | 2026-09-05 | [read in full from the repost 2026-09-05; print not held] |
| [#wangzhenfu2004](#wangzhenfu2004) | read | 2026-09-05 | [read in full 2026-09-05 from the CNKI text layer, in which 匚 prints as 巨 and Arabic numerals are dropped; pp. 10, 14, 15 and 16 verified on the page image (the 文章編號 and 收稿 date are read from the image); pp. 11–13 text layer only; quotations follow the journal's simplified-character text] |
| [#chenrenren2005](#chenrenren2005) | read | 2026-08-20, 2026-09-05 | [read in full 2026-08-20 (visual); the four passages quoted here re-verified against the PDF's text layer 2026-09-05; the 谢金良 original NOT obtained; 王振复's obtained and read 2026-09-05] |
| [#fangzhensan2005](#fangzhensan2005) | read | 2026-08-16, 2026-08-20, 2026-09-03 | [read in full 2026-08-16; table transcribed twice independently, cell-identical, 2026-08-20; frame re-verified from the PDF's first page 2026-09-03] |
| [#xiexiangrong2005](#xiexiangrong2005) | read | 2026-08-16, 2026-09-05 | [read in full 2026-08-16, audited the same day with four claims of that read corrected; key passages (結語, the eight, the fading instances, the 俞琰 quotation) re-verified from the PDF's simplified-character text layer 2026-09-05; journal p. 32 held via the following article] |
| [#kondo2005](#kondo2005) | read | 2026-08-16, 2026-09-04 | [analyzed via the Chinese translation 2026-08-16; read in full via the Chinese translation 2026-09-04; Japanese original not obtained] |
| [#sun-li2008](#sun-li2008) | added | 2026-09-05 | *(Added 2026-09-05.)* |
| [#sun-li2008](#sun-li2008) | read | 2026-09-04 | [read in full 2026-09-04 from the preserved HTML; glyph images lost] |
| [#hezeheng2009](#hezeheng2009) | read | 2026-09-03, 2026-09-04 | [read in full from page images 2026-09-03; symbol passages pp. 73–93 re-read 2026-09-04; the held PDF's text layer is empty] |
| [#wuyong2013](#wuyong2013) | added | 2026-09-05 | *(Added 2026-09-05.)* |
| [#wuyong2013](#wuyong2013) | read | 2026-09-03, 2026-09-04 | [read in part from the extracted text 2026-09-03 and 2026-09-04 — head, symbol table, 匚/艮/function passages, conclusion; NOT read end to end] |
| [#lishangxin2002](#lishangxin2002) | read | 2026-08-16 | [analyzed 2026-08-16; free PDF from the Shandong University 易學 centre] |
| [#li2007](#li2007) | read | 2026-08-24, 2026-08-27 | [analyzed first-hand 2026-08-24; principles extracted verbatim and adjudicated 2026-08-27] |
| [#chenrenren2013](#chenrenren2013) | read | 2026-09-03, 2026-10-08 | [read in full from the extracted text 2026-09-03; the CNKI text layer drops Arabic numerals; the count is printed — 「共11对22个自然卦」 (p. 67; also p. 61) — page-verified 2026-10-08; frame verified from the PDF's first page] |
| [#suenaga2012](#suenaga2012) | read | 2026-07 | [analyzed 2026-07; obtained via Hiroshima OA] |
| [#luojianjin2015](#luojianjin2015) | read | 2026-07-30 | [analyzed 2026-07-30] |
| [#suli2019](#suli2019) | read | 2026-08, 2026-08-27 | [read in full 2026-08; adjudicated 2026-08-27] |
| [#suli2019b](#suli2019b) | read | 2026-10-09 | [read in full 2026-10-09] |
| [#sunxiangdong2020](#sunxiangdong2020) | read | 2026-10-09 | [read in full 2026-10-09] |
| [#chenzhuangwei2007](#chenzhuangwei2007) | read | 2026-08, 2026-08-24, 2026-08-27 | [read in full 2026-08; adjudicated 2026-08-24, re-checked 2026-08-27] |
| [#huangshisheng1997](#huangshisheng1997) | read | 2026-08-24, 2026-08-27, 2026-09-04 | [obtained and read first-hand 2026-08-24; adjudicated 2026-08-27; characterisation corrected 2026-09-04] |
| [#guanxiaosi1995](#guanxiaosi1995) | read | 2026-08, 2026-08-27, 2026-09-04 | [read in full 2026-08; adjudicated 2026-08-27; both papers re-read from page images 2026-09-04, characterisation of the 2004 title corrected, verdict unchanged] |
| [#shiningzhong2011](#shiningzhong2011) | read | 2026-08, 2026-08-27 | [read in full 2026-08; adjudicated 2026-08-27] |
| [#caifeizhou2020](#caifeizhou2020) | read | 2026-08, 2026-08-27 | [read in full 2026-08; adjudicated 2026-08-27] |
| [#lizhen2020](#lizhen2020) | read | 2026-10-08, 2026-10-09 | [read in full 2026-10-08 from open-access reposts; page numbers from the paginated CNKI PDF, 2026-10-09] |
| [#liuyongkun2024](#liuyongkun2024) | read | 2026-08, 2026-08-27 | [read in full 2026-08; adjudicated 2026-08-27] |
| [#wanglindong2024](#wanglindong2024) | read | 2026-08, 2026-08-27 | [read in full 2026-08; adjudicated 2026-08-27] |
| [#demoura-ullrich2021](#demoura-ullrich2021) | added | 2026-11-10 | *(Added 2026-11-10.)* |
| [#clarke1987](#clarke1987) | read | 2026-07-09 | [analyzed 2026-07-09 — OUT-OF-SCOPE: divination mechanics, not the ordering. Computes yarrow-stalk vs. three-coin line-change probabilities over the 4,096 = 64×64 cast → related-hexagram space and derives a hexagram study-prioritization heuristic; never permutes or statistically tests the King Wen sequence, so not found to be prior art for any ROAE null-model / ordering result. Appears in the same JCP 14:1 issue as Hacker (1987), immediately following it. Cites Gardner (1974, *Scientific American*) for the yarrow 1/16-yin vs. 3/16-yang per-line change probabilities — divination content from the same Jan-1974 column cited in full at [Gardner (1974)](#gardner1974); Clarke builds on its divination-probability content, ROAE leans on its ordering-problem statement. Background only.] |
| [#ge2026](#ge2026) | read | 2026-07-08, 2026-07-09 | [analyzed 2026-07-08; timing + independent-computation framing added 2026-07-09] |
| [#hacker1982](#hacker1982) | read | 2026-07-08 | [analyzed 2026-07-08 — OUT-OF-SCOPE: guaqi calendar/temperature assignment (monthly yang-line counts correlate ~.96 with temperature records), not the King Wen 64-order; no C1–C5. Background only.] |
| [#hacker1983](#hacker1983) | read | 2026-07-08 | [analyzed 2026-07-08 — OUT-OF-SCOPE: the **8-trigram** Later Heaven (bagua) arrangement (a magic-square generative recipe for the trigram circle), a different object from ROAE's 64-hexagram order. Background only.] |
| [#hershock1991](#hershock1991) | read | 2026-07-10 | [analyzed 2026-07-10] |
| [#lishangxin2008a](#lishangxin2008a) | read | 2026-10-09 | [read in full 2026-10-09] |
| [#olsvanger1948](#olsvanger1948) | read | 2026-07-08 | [analyzed first-hand 2026-07-08] |
| [#schoter1998](#schoter1998) | read | 2026-07 | [read in full 2026-07; previously analyzed via mirror] |
| [#marshall-biroco](#marshall-biroco) | read | 2026-07, 2026-07-19 | [swept 2026-07; attribution corrected 2026-07-19 — the entry previously misattributed the site to "Steve Moore." Legacy anchor `moore-biroco` retained for inbound links.] |
| [#meyer1998](#meyer1998) | read | 2026-07-04 | [analyzed 2026-07-04] |
| [#yinjiangcheng2023](#yinjiangcheng2023) | read | 2026-10-09 | [read in full 2026-10-09] |
| [#benjamini-yekutieli2001](#benjamini-yekutieli2001) | added | 2026-11-13 | (added 2026-11-13, CX-37C-K) |

### Later entries, additions and readings

The table above is closed: it holds the dated notes that were moved out of the entries. An entry added later is
written with no date of reading or addition in it. For those entries, and for later additions to an entry and later
readings of a source, the dated record is a section of [HISTORY.md](HISTORY.md), named in the last column. That
section holds one record of the form `appendix-row: #anchor | kind | date(s)` for each row here. Kinds: "new", the
entry was added on that date; "added", text was added to an entry that already stood; "read", the source was consulted.

| anchor | kind | date(s) | HISTORY.md section that holds the dated record |
|---|---|---|---|
| [#xingwen1997](#xingwen1997) | new | 2026-12-13 | 2026-12-15 — CITATIONS.md's appendix takes rows for later entries, each checked against HISTORY.md |
| [#xingwen1997](#xingwen1997) | read | 2026-12 | 2026-12-15 — CITATIONS.md's appendix takes rows for later entries, each checked against HISTORY.md |
| [#xingwen1996](#xingwen1996) | added | 2026-12-13 | 2026-12-15 — CITATIONS.md's appendix takes rows for later entries, each checked against HISTORY.md |
| [#shen1936](#shen1936) | added | 2026-12-13 | 2026-12-15 — CITATIONS.md's appendix takes rows for later entries, each checked against HISTORY.md |
