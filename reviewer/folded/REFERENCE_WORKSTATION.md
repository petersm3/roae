# Reference workstation: building and checking the folded f/g/t catalog on one 16 GB machine

## 1. What the catalog is (plain version)

- The project counts the ways to order the 64 I Ching hexagrams under four rules. The full count has 40 digits.
- To answer questions about those orders without listing them, the project built three big tables, called ladders:
  **f** (can this half-finished order still be finished?), **g** (how many ways are there to finish it from here?)
  and **t** (how much work would it take to search this branch to the bottom?). Each ladder has 32 layers, one per
  number of placed pairs. Together they take about 15 TB.
- Many rows of those tables are copies of each other under the problem's symmetries. The **folded f/g/t catalog**
  stores each symmetry family once: 96 layers in 224 files, **3,639,977,581,054 bytes (about 3.64 TB)**.
- Every original 15 TB layer is meant to be rebuildable, exactly, from the folded catalog. The test of that is steps
  Q5 to Q7 in section 6; section 6.1 gives the result.
- This page shows what it takes, in hardware **and in time**, to build the folded catalog from nothing on one
  ordinary workstation and to compare it with the published one.

## 2. The hardware

### 2.1 The exact machine

This page calls this machine "the P3" or "the reference workstation".

| part | what we used |
|---|---|
| computer | Lenovo ThinkStation P3 Ultra SFF Gen 2 |
| CPU | Intel Core Ultra 5 235: 14 cores (6 performance + 8 efficiency), 14 threads (no hyperthreading) |
| memory | 16 GB ECC. Not expanded (see section 7 for what more memory would change) |
| data drives | 2 x Samsung 990 PRO 4 TB NVMe (model MZ-V9P4T0B, no heatsink), in two PCIe 4.0 M.2 slots, joined as **one RAID0 ext4 volume, about 7.27 TiB** |
| system drive | a separate drive in another slot. The operating system never sits on the data volume |
| operating system | Ubuntu 26.04.1 LTS, with that release's own packages (section 3.1) |

### 2.2 Why this class of machine

- **Memory is the hard limit.** Every program in the build works in a fixed amount of memory and spills the rest to
  disk. With the settings below no program is expected to hold more than about 11.5 GB; the measured peaks are in
  section 4.1.
- **Disk space is the next limit.** The build needs one filesystem with at least **7.0 TiB free** at the start; the
  build program refuses to start with less. One 4 TB drive is too small (the build's scratch space alone reached
  3.48 TiB at one layer on the reference workstation). Two 4 TB drives in RAID0 give one volume of about 7.27 TiB.
- **Use NVMe, not USB or network disks.** The checks after the build read the catalog many times:
  13.59 TB of reads in step Q6 of section 6 alone (one layer of each ladder, three of the 96), MEASURED. The read
  bytes of step Q7 (all 96 layers) were not measured. On fast NVMe the CPU is the limit; on a slow disk the disk
  would be.
- **More cores help the builders more than the checks.** The layer builders use all 14 threads. The slowest part,
  the build's own cross-checks, keeps far fewer cores busy; section 4.1 gives the measured average for each stage.
- RAID0 has no redundancy. If a drive fails you lose the catalog, but you can rebuild it, and the hash lists that
  prove a rebuild is right are small text files in the repository.

## 3. Setup

**The commands on this page are short forms.** The reference build was run from longer scripts that are not
published. They do the same steps and test more around each one. The main things they test and these short forms do
not: each drive's size and serial number against a written record; that neither drive holds the operating system or
swap; that the two members of the new array are the two recorded drives; that `mdadm.conf` and `fstab` each hold
exactly one line for the volume; the hashes of the build program, of `verify.c` and of the reference files before
every start; that the stage before ended with a pass; and each stage's records against the published ones before the
next stage starts. Where a short form leaves a check to your eye, the text says so. The short forms were not run on
the reference workstation. They were tested on another machine, against stand-ins for the commands that need
administrator rights: no short form has formatted a drive or run a full build. The times on this page were measured
with the longer scripts.

### 3.1 Toolchain (record yours; zlib decides the file bytes)

The builders and checks are modes of `verify.c` (`--fold-build-f`, `--fold-build-gt --kind g|t`, `--fold-cut`). Build
it with `gcc -O2 -o verify verify.c -lz -lpthread -lm`. The program's own hash depends on the compiler and libraries,
so it is recorded, not required: program sha256 `18a44f832ff72ffa6cedbf825ff8b82c542a1de51b2002c0d063ba58cb6b52bb` (the last build launch's `bin/verify`; the first two launches' programs were overwritten, not measured); `verify.c` sha256 `f6612f598d55961b9b39cc6631ca48729a70a5f2481992fc4caf23136b71c927` in all three launches. At the build
commit (section 4) the source file's sha256 must be `161a456160a76ac030b7556cba752556c9fba191df403ad537173b7733224368`. The reference workstation built with a
`verify.c` that holds the same folded-catalog section and dispatch line, sha256
`f6612f598d55961b9b39cc6631ca48729a70a5f2481992fc4caf23136b71c927`; section 4 says how to make that file again.

There are two levels of "the same":
- **Same catalog:** each layer's decompressed content has the sha256 in `FOLDED_MANIFEST.tsv`. This does not depend
  on the compressor.
- **Same file bytes:** each file's sha256 and md5 match `FOLDED_FILES.tsv`. The files are made of zlib level-6
  blocks, so equal bytes need the **same zlib build**. A different zlib can give different file hashes while the
  content hashes still match. That is not an error in the data, but say which case you got.

| item | version used for the reference build |
|---|---|
| OS | Ubuntu 24.04.5 LTS |
| gcc | 13.3.0 (`gcc-13`, `g++-13`, `cpp-13`, `libgcc-13-dev` `13.3.0-6ubuntu2~24.04.1`; the `gcc`, `g++`, `cpp` packages `4:13.2.0-7ubuntu1`) |
| binutils | `2.42-4ubuntu2.11` |
| libc6, libc6-dev | `2.39-0ubuntu8.12` |
| **zlib** (decides the file bytes) | **`zlib1g` / `zlib1g-dev` `1:1.3.dfsg-3.1ubuntu2.3`** (runtime version 1.3) |
| python3 | not pinned (Python does not touch the catalog bytes); the reference build had `python3` `3.12.3-0ubuntu2.1`, `python3.12` `3.12.3-1ubuntu0.17` |
| coreutils | `9.4-3ubuntu6.3` |
| bash | 5.2.21 |
| catalog format | FOLDV2, block 65,536 entries, zlib level 6 |

The table gives the versions of the reference build: the build of the published catalog, on a larger server, under
Ubuntu 24.04.5 LTS. The reference workstation runs Ubuntu 26.04.1 LTS with that release's own packages, not the versions
in the table; what it had is in its toolchain record at the end of this section. Before the workstation build, an
earlier form of the build script and its small-n test was run at n = 9 on another Ubuntu 26.04.1 machine with that
release's packages (gcc 15.2.0, zlib 1.3.1): it wrote the same stored-file bytes. The same test also passed in an Ubuntu
24.04 container with the versions in the table. On Ubuntu 26.04 the everyday tools (`sort`, `sha256sum`, `timeout` and
others) are the Rust coreutils, not GNU coreutils; that n = 9 run used them.

```bash
sudo apt-get update
sudo apt-get install -y build-essential zlib1g-dev python3 patch time git \
  mdadm sysstat bc nvme-cli smartmontools tmux
# record what you got, BEFORE placing any hold; every line must start with "ii "
for p in gcc-15 g++-15 cpp-15 libgcc-15-dev gcc g++ cpp binutils libc6 libc6-dev zlib1g zlib1g-dev libgomp1 \
         coreutils rust-coreutils bash python3 patch; do
  dpkg-query -W -f='${db:Status-Abbrev}|${Package} ${Version}\n' "$p"; done
gcc -dumpfullversion; bash --version | head -n 1; python3 --version; sort --version | head -n 1
sudo apt-mark hold gcc-15 g++-15 cpp-15 libgcc-15-dev gcc g++ cpp binutils libc6 libc6-dev zlib1g zlib1g-dev libgomp1 \
  coreutils rust-coreutils bash
apt-mark showhold                        # those 16 packages
```

These are the release's own packages, not pinned versions, so the install does not stop when Ubuntu replaces one with a
newer build; what you get later can differ from the workstation's record. Do not install updates between the start of
the build and the end of the checks: the holds and the timer line below are for that. The stored file bytes depend on
the zlib build and may depend on the gcc build, so record the versions you got, check zlib above all, and say so with
any result. The first line of the catalog's `UNIVERSE.txt` also records `zlib=` and `gcc=` as the build saw them. Python
does not touch the catalog bytes. Holding `libc6` and `zlib1g` skips their security updates while they are held; release
the holds (`sudo apt-mark unhold ...`) after the build and the checks.

Before the first stage, run the small-n test of [FOLDED_FORMAT.md](FOLDED_FORMAT.md) section 13 in `all` mode. It must
end `TEST_BUILD_FOLDED=PASS`. If it ends `INCOMPLETE`, this machine's zlib wrote other file bytes than the pinned ones
at a small size: do not expect the same file bytes from the full build (section 5 says how to tell "same catalog" from
"same bytes").

Also turn off the automatic upgrade timers for the length of the run, so no package changes under a running build:

```bash
sudo systemctl disable --now apt-daily.timer apt-daily-upgrade.timer
```

Turn them on again after the checks, with `enable --now` in place of `disable --now`.

What the P3 actually had: Ubuntu 26.04.1 LTS, gcc 15.2.0, zlib 1.3.1 (`dpkg_zlib1g=1:1.3.dfsg+really1.3.1-1ubuntu3.2`), binutils 2.46-3ubuntu2.2, libc6 2.43-2ubuntu2.8, python3 3.14.4, bash 5.3.9, 16 packages held. This is not the reference build's record (Ubuntu 24.04.5, gcc 13.3.0, zlib 1.3).

After this record was taken, 22 packages were upgraded during the t stage and at least six were installed. None of the
16 held packages changed. One recorded package, `patch`, changed, from `2.8-2ubuntu0.26.04.1` to
`2.8-2ubuntu0.26.04.2`, before the reader of section 6 was built; the makers check the patched
source's sha256, so the reader's source is the pinned one.

### 3.2 The data volume (one volume across both drives)

Name drives by serial number, never by `/dev/nvme0n1`-style names: those can change order between boots. Never
format a drive that already holds a filesystem, and never use `mkfs -F`.

**What keeps the data safe is the check before the format, not `mkfs`.** `mkfs` asks before overwriting an
existing filesystem only when its input and its output are both the terminal. From a script, or with its input
redirected (for example `< /dev/null`), it formats without asking. So: check first, stop on any surprise, and run
`mkfs` by hand at the terminal, with no redirect and never with `-F`.

First find the two drives (this only reads):

```bash
lsblk -b -o NAME,MODEL,SERIAL,SIZE,FSTYPE,MOUNTPOINTS         # the two 990 PRO drives, by serial and size; partitions show too
```

Then run the four blocks below one at a time. Do not paste them together. Go on only when a block ends with its
PASS line.

The two lines below that write to the drives, `mdadm --create` and `mkfs.ext4`, are the lines that were run on the
reference workstation, with the same options. The checks around them are a shortened form of the checks that were
run there.

```bash
# 1 of 4: read-only checks. They write nothing.
SERA=          # set this: the serial of drive A, as printed on its label
SERB=          # set this: the serial of drive B
A=/dev/disk/by-id/nvme-Samsung_SSD_990_PRO_4TB_$SERA; B=/dev/disk/by-id/nvme-Samsung_SSD_990_PRO_4TB_$SERB
ok=1
[ -n "$SERA" ] && [ -n "$SERB" ] && [ "$SERA" != "$SERB" ] && [ -b "$A" ] && [ -b "$B" ] || ok=0
for d in "$A" "$B"; do
  w=$(sudo wipefs --no-act "$d") && [ -z "$w" ] || ok=0              # no filesystem or RAID signature
  sudo blkid -p "$d" > /dev/null 2>&1; [ $? = 2 ] || ok=0            # 2 = nothing found
  n=$(lsblk -n -o NAME "$d" | wc -l); [ "$n" = 1 ] || ok=0           # no partitions
  m=$(lsblk -n -o MOUNTPOINTS "$d") && [ -z "${m//[[:space:]]/}" ] || ok=0
done
s=$(sudo mdadm --detail --scan) && [ -z "$s" ] || ok=0               # no RAID array of any kind yet
grep -q '^md' /proc/mdstat; [ $? = 1 ] || ok=0
[ $ok = 1 ] && echo CHECKS=PASS || echo "CHECKS=FAIL: stop here and do not run the next block"
```

```bash
# 2 of 4: make the array. This overwrites the start of both drives. It runs only after CHECKS=PASS.
if [ "${ok:-0}" = 1 ]; then
  sudo mdadm --create /dev/md/fold --name=fold --level=0 --raid-devices=2 --chunk=512 "$A" "$B" && echo CREATE=PASS
                                         # if mdadm asks "Continue creating array?", answer n and stop: a check was wrong
else echo "CREATE=NOT RUN: block 1 did not end with CHECKS=PASS"; fi
```

```bash
# 3 of 4: read-only checks of the new array.
fmt_ok=0; MD=$(readlink -e /dev/md/fold) || echo "no array at /dev/md/fold"
sudo mdadm --detail "$MD"                # Raid Level : raid0, Raid Devices : 2, and two member devices
lsblk -d -o NAME,SERIAL,SIZE "$A" "$B"   # these two NAMEs are the two members above
sudo blkid -p "$MD" > /dev/null 2>&1; rc=$?; echo "rc=$rc"          # must be rc=2: nothing on the new array
[ -n "$MD" ] && [ -b "$MD" ] && [ "$rc" = 2 ] && fmt_ok=1
[ $fmt_ok = 1 ] && echo ARRAY_CHECKS=PASS || echo "ARRAY_CHECKS=FAIL: stop here and do not format"
```

Compare the member names by eye: the two NAMEs that `lsblk` printed must be the two member devices that
`mdadm --detail` printed. Only then type the last block, at the terminal, never from a script:

```bash
# 4 of 4: format the array. This writes a new empty filesystem on it. It runs only after ARRAY_CHECKS=PASS.
if [ "${fmt_ok:-0}" = 1 ]; then
  sudo mkfs.ext4 -L fold -m 0 -T largefile "$MD"
                                         # at the terminal, no redirect, never -F; if it asks "Proceed anyway?", answer n and stop
else echo "FORMAT=NOT RUN: the array checks did not pass"; fi
```

These checks cannot see data in a layout they do not know. Use them only on drives you know are new or empty.

Make the volume come back by itself after a restart: record the array in `mdadm.conf`, add one `fstab` line, then
restart once and check.

```bash
MD=$(readlink -e /dev/md/fold) && sudo mdadm --detail --brief "$MD" | sed 's#^ARRAY [^ ]*#ARRAY /dev/md/fold#' | sudo tee -a /etc/mdadm/mdadm.conf   # once; the line must name /dev/md/fold, not the node; then exactly one uncommented ARRAY line has this UUID
sudo update-initramfs -u
MD=$(readlink -e /dev/md/fold) && U=$(sudo blkid -o value -s UUID "$MD") && [ -n "$U" ] \
  && echo "UUID=$U /mnt/fold ext4 noatime,nodelalloc,nofail 0 2" | sudo tee -a /etc/fstab \
  || echo "STOP: no array or no filesystem UUID; no fstab line was written"                  # once; no other line may mount /mnt/fold
sudo mkdir -p /mnt/fold && sudo mount /mnt/fold && sudo chown "$USER" /mnt/fold
findmnt -n -o SOURCE,UUID,OPTIONS --mountpoint /mnt/fold   # SOURCE is the device that "readlink -e /dev/md/fold" prints; UUID is $U
df -B1 --output=avail /mnt/fold          # must be at least 7,696,581,394,432 bytes (7.0 TiB)
```

Then restart once:

```bash
sudo reboot
```

After the restart, before anything else touches the volume:

```bash
readlink -e /dev/md/fold
findmnt -n -o SOURCE,UUID,OPTIONS --mountpoint /mnt/fold   # mounted by itself: the same SOURCE as the line above, the same UUID as before
```

On the reference workstation the `mdadm.conf` line was first written without the `sed` step and named the node
(`/dev/md127`); `/dev/md/fold` was missing after the restart. The line was changed to name `/dev/md/fold`, and the
second restart passed.

- `nofail` lets the machine start even if the volume is missing. So every build job stops if `/mnt/fold` is not a
  mount point, and prints the source and UUID for you to compare (section 4).
- `nodelalloc` places blocks when they are written. It copies the mount of the disk the published catalog was built
  on; its effect on speed here is not measured.
- A drive that already holds data is cleared only on purpose, by its owner, with `wipefs -a`, as its own step.

Commands that need administrator rights, and what each does. Read-only: `wipefs --no-act`, `blkid`,
`mdadm --detail`, `mdadm --detail --scan`. They change the system: `apt-get install` and `apt-mark hold` (packages);
`systemctl disable --now` (the two automatic upgrade timers); **`mdadm --create` (overwrites the start of both
drives)**; **`mkfs.ext4` (writes a new empty filesystem on the array)**; `tee -a /etc/mdadm/mdadm.conf`,
`update-initramfs -u` and `tee -a /etc/fstab` (boot configuration); `mkdir`, `mount`, `chown` (the mount point);
`reboot`; `systemd-run` (starts the build inside a memory-capped group; the build itself runs as you, not as root).

On the P3: 7,997,583,982,592 bytes (7.27 TiB).

### 3.3 Settings for a run of many days

- Turn off sleep and suspend. Run the build inside `tmux`. A hang-up stops the build cleanly; it can be resumed.
- Raise the open-file limit to 65,536 **inside** the memory-capped job. At 8 GB the builders keep more than 1,024
  run files open on the largest layers.
- Run each long job under a hard memory cap, so a runaway job is killed and the desktop survives.

**The reference settings** (state all three with any time you report):

| setting | value | what it does |
|---|---|---|
| memory cap for the whole job | `MemoryMax=14G`, swap off | leaves about 0.4 GiB outside the cap on this machine (it reports 15,486,042,112 bytes); the build ran with that |
| builder memory | `--mem-mb 8000` | the layer builders' working memory; they spill to disk beyond it |
| check memory | `--check-mem-gb 10.5` | how much of a layer the cross-checks hold at once (section 7) |
| threads | `--threads 14` | one per core |
| step time limit | `--step-timeout 259200` (72 h) | the default 12 h would kill the longest checks |

## 4. Building the catalog from nothing

The build reads no data. It starts from the rules and builds every layer from the one before it: g from layer 31
down to 0, then f from 0 up to 31, then t from 31 down to 0. Run it as three jobs, one per ladder.

For every layer the build program (`reviewer/folded/build_folded.sh`) does these steps, in order:
1. **build** the layer with all 14 threads;
2. **store** it: compress it into the catalog and take its content hash;
3. **check** it against its neighbours with `verify --fold-cut` (the identities below). A layer is never marked
   done without its checks;
4. **verify** the stored files by unpacking them and comparing with the raw layer, then hash every file (sha256
   and md5);
5. write the layer's **done record**. After a clean stop, the same command resumes from the next layer. After a power
   cut or a hard kill, see section 8.

Three programs do this work:
- **The builders and checks** are the modes of `verify.c` named in section 3.1.
- **The store program** writes and compresses the stored files (step 2). The build also uses it to unpack them again
  (step 4, and to rebuild from the catalog the earlier layers that a layer needs as inputs). Its source is this repository's `solve.c` at commit
  `8af5e55c8eed` with the patch `reviewer/folded/solve_fold_r1.patch` applied. The patch file's sha256 is
  `113b344947d4e8d8aa2795f10cee5aceee27d85e9e3763dffe874476a2958358`. The patched source's sha256 is
  `2cc4aec66381b576da4feca388991a42e0cd438bd8b59387ee07ea2b0df42374`. That source is, byte for byte, the source that
  was built and run for the published files and on the reference workstation: the first line of each catalog's
  `UNIVERSE.txt` and every done record carry `solve_fold=` with that sha256. The build program makes it with
  `reviewer/folded/make_solve_fold_r1.sh`, which checks the base file, the patch and the patched source against their
  hashes before it compiles. It is not the reader of section 6: no read-back step on this page uses it.
- **The build program.** The build script in this repository, `reviewer/folded/build_folded.sh`, is not the exact file used on the reference workstation. The workstation's script (sha256 `1496e2d628c8d7b74608ff6d87c417ed2acde15bdd36a1d8ffdc7739f61fb1a5`, not published) is an earlier form of it that also holds code for copying the stored files to a remote store. That code is not used in the workstation build, and it is removed here; file names and paths were changed to this repository's, and comments and a few messages were reworded. No check, comparison or stop condition on the path the workstation build takes was changed. Run side by side at n = 9 and n = 16 with the same `verify.c`, the two scripts wrote byte-identical layer files, file lists and manifests; their records differ only in the run id, the times and the measured peak sizes. The published script has not been run at n = 31.

  With `--gate-only` or `--require-done`, a destination that has no stored `UNIVERSE.txt` is refused before anything is written to it. The script that ran refused later, after it had made the catalog directory and written its marker, `FOLDED_UNIVERSE.txt` and the three store manifests there. Because this refusal now comes first, a run that would also have stopped for another start check (overlapping directories, a catalog that is not the script's, too little free space, a catalog that cannot be read) stops with `DEST_REQUIRED_STAGE_MISSING` (exit 8) where the script that ran gave the other reason (exit 12 or 3).

The pins of every program are in `reviewer/folded/FOLDED_FORMAT.md`, section 13.

Work in a full clone of this repository, not a shallow clone: the build program reads `solve.c` at commit
`8af5e55c8eed` from the clone's history to build the store program. The folded-catalog code of `verify.c` entered the
repository in commit `d9a164e19a41455d2d72fbcfd6b142d469798f41`.
That commit's `verify.c` has sha256 `161a456160a76ac030b7556cba752556c9fba191df403ad537173b7733224368`. Later commits
changed other lines of `verify.c` (its usage text), so in a checkout of such a commit the hash check at the top of the
block below prints FAILED. Run the blocks of this section in a second checkout, of commit
`becff7723a3d355e7332ccb2cbaa5b4dee7dd827`: there `verify.c` has that sha256, and `reviewer/folded/build_folded.sh`
and `reviewer/folded/test_build_folded.sh` are the files pinned in [FOLDED_FORMAT.md](FOLDED_FORMAT.md) section 13.
Make it once, from the top directory of your clone (`../fold-src` is an example path; the second checkout reads the
clone's objects, so keep the clone):

```bash
git clone --shared . ../fold-src && git -C ../fold-src checkout --detach becff7723a3d355e7332ccb2cbaa5b4dee7dd827
```

The reference workstation did not build with the build commit's `verify.c`. It built with an older form of `verify.c`, sha256
`f6612f598d55961b9b39cc6631ca48729a70a5f2481992fc4caf23136b71c927`, which holds the same folded-catalog section and the same
dispatch line, byte for byte; the other modes of the public file carry later fixes. That file can be made again from
this repository: take `verify.c` at commit `bc6c5ccbbb67adbf3d7119ff2e28831cef3098f8` (sha256
`e3540e64ab68ac4926f5f71dc119e575cc5b8485a0dbc728de26019882824ef7`), replace its one line that holds
`strcmp(argv[1], "--c67-join") == 0` with the build commit's line that holds `strncmp(argv[1], "--fold-", 7)`, and
append the build commit's file from two lines above the line ` * FOLDED-CATALOG BUILDERS AND CHECKS` to its end. The
block below does this in the second checkout above, whose `verify.c` is the build commit's file, and writes the file
to `$D/work/p3src/verify.c`.
To resume or gate a catalog that the workstation's file built, give the build script `--src $D/work/p3src`: the
script compares the `verify_c=` value in the catalog's records with the source file, and the public file's value
differs.

```bash
D=/mnt/fold; mkdir -p "$D/work/p3src"
python3 - "$D/work/p3src/verify.c" <<'EOF'   # run in the top directory of the second checkout (commit becff772)
import hashlib, subprocess, sys
old = subprocess.run(["git", "show", "bc6c5ccbbb67adbf3d7119ff2e28831cef3098f8:verify.c"],
                     capture_output=True, check=True).stdout.split(b"\n")
new = open("verify.c", "rb").read()
line = [x for x in new.split(b"\n") if b'strncmp(argv[1], "--fold-", 7)' in x]
join = [i for i, x in enumerate(old) if b'strcmp(argv[1], "--c67-join") == 0' in x]
assert len(line) == 1 and len(join) == 1
old[join[0]] = line[0]
s = new.index(b" * FOLDED-CATALOG BUILDERS AND CHECKS")
k = new.rindex(b"\n", 0, new.rindex(b"\n", 0, s - 1))
out = b"\n".join(old) + new[k + 1:]
digest = hashlib.sha256(out).hexdigest()
assert digest == "f6612f598d55961b9b39cc6631ca48729a70a5f2481992fc4caf23136b71c927", digest   # any other value: stop, write nothing
open(sys.argv[1], "wb").write(out)
print(digest)   # prints f6612f598d55961b9b39cc6631ca48729a70a5f2481992fc4caf23136b71c927
EOF
```

To try the script at a small size first, see [FOLDED_FORMAT.md](FOLDED_FORMAT.md) section 13.

The checks, in plain words:
- **I1** (f stage): f times g, summed over every state of a layer, must equal the 40-digit total N at every layer.
- **I2** (g stage): each g value must equal the sum of its children's g values. **Row set**: every row that should
  exist does.
- **I3** (t stage): each t value must equal 1 plus the sum of its children's t values.
- **I4 + I6** (t stage): t's dead-end marks match f, and t summed against f gives the right running total.
- **I5** (end): g at the root = N, and t at the root = the tree-size total; both 40-digit numbers must match.

Three things are recomputed or checked at **every** start of a job, the first start and every resume:
- **The start minimum.** The build program refuses to start with less free space than `--min-free-start` (default
  7 TiB). Once layers are stored, the volume can no longer show 7 TiB free, so each start passes 7 TiB
  (7,696,581,394,432 bytes) **less the bytes the finished layers already store**: the sum of the sizes on the `file`
  lines of the done records in `catalog/done/`. This is the same test as from an empty volume; it does not lower
  the bar (if the done directory holds only the build's own records and their files; the reference run's launch
  script tested that, this short form does not). Never type a fixed number.
- **The stage before is done.** The f job passes `--require-done g` and the t job `--require-done f`, so an f or t
  job on an empty or wrong catalog stops instead of starting over from g.
- **The limits inside the memory-capped job.** The open-file limit (65,536), the user (not root), `memory.max`
  (14 GiB = 15,032,385,536 bytes) and `memory.swap.max` (0) are read from inside the job; on any difference it exits
  90 before the build program starts.

```bash
D=/mnt/fold; L=$D/work/build; mkdir -p "$L"
FOLD=          # set this: the reviewer/folded directory of the second checkout (commit becff772; it holds build_folded.sh and expected/)
SRC=           # set this: the top directory of the second checkout (it holds verify.c)
echo "161a456160a76ac030b7556cba752556c9fba191df403ad537173b7733224368  $SRC/verify.c" | sha256sum -c -   # must print OK; if SRC is $D/work/p3src, use the f6612f59... value of the block above instead; verify.c is plain text, hashed as raw bytes (no gzip step)
run_stage(){            # usage: run_stage g|f|t   (one job per ladder; run it again with the same stage to resume)
  [ -f "$SRC/verify.c" ] && [ -f "$FOLD/build_folded.sh" ] || { echo "set SRC and FOLD first"; return 1; }
  local S=$1 RQ=() S_DONE MFS T
  case $S in f) RQ=(--require-done g);; t) RQ=(--require-done f);; esac
  findmnt -n -o SOURCE,UUID --mountpoint "$D" || return 1     # the volume is mounted, from the array, with its UUID
  S_DONE=$(find "$D/b1/catalog/done" -maxdepth 1 -type f -name '*.done' -exec cat {} + 2>/dev/null \
           | awk '$1 == "file" { s += $3 } END { printf "%d\n", s + 0 }')
  MFS=$((7696581394432 - S_DONE)); T=$(date -u +%Y%m%dT%H%M%SZ)
  echo "stage=$S S_DONE=$S_DONE MIN_FREE_START=$MFS" | tee "$L/${S}_$T.err"
  ulimit -n 65536 || return 1
  sudo systemd-run --quiet --scope --expand-environment=no -p MemoryMax=14G -p MemorySwapMax=0 -p OOMPolicy=continue -- \
    setpriv --reuid="$(id -u)" --regid="$(id -g)" --init-groups bash -c \
    'n=$(ulimit -n); cg=$(cut -d: -f3 /proc/self/cgroup); mm=$(cat "/sys/fs/cgroup$cg/memory.max"); sm=$(cat "/sys/fs/cgroup$cg/memory.swap.max")
     echo "ULIMIT_N_SCOPE=$n DRIVER_PID=$$ uid=$(id -u) memory.max=$mm swap.max=$sm" >&2
     [ "$n" = 65536 ] && [ "$(id -u)" != 0 ] && [ "$mm" = "$1" ] && [ "$sm" = 0 ] || { echo "SCOPE_GATE=FAIL n=$n uid=$(id -u) memory.max=$mm swap.max=$sm" >&2; exit 90; }
     shift; exec "$@"' _ 15032385536 \
    bash "$FOLD/build_folded.sh" --target workstation --gdomain all --digest packer --verify compare \
      --threads 14 --mem-mb 8000 --chunk-mb 1024 --step-timeout 259200 --src "$SRC" \
      --scratch "$D/b1/scratch" --catalog "$D/b1/catalog" --out "$D/b1/out" \
      --check-mem-gb 10.5 --stop-after $S --min-free-start "$MFS" "${RQ[@]}" \
      --expect-kcd "$FOLD/expected/n31_expect_kcd.txt" --expect-kcd-gall "$FOLD/expected/n31_expect_kcd_gall.txt" \
      > "$L/${S}_$T.out" 2>> "$L/${S}_$T.err" < /dev/null
  echo "stage=$S rc=$?"; grep -E '^(BUILD_FOLDED|STOP_REASON|SAFE_TO_DEALLOCATE)=' "$L/${S}_$T.out"
}
```

Two settings of `systemd-run` in that command matter. They were tested on Ubuntu 26.04.1 (systemd 259) only.
`-p OOMPolicy=continue` keeps the build script running when the kernel kills one of its programs for memory, so the
build can stop with its own `reason=BUILD_FAIL` line (section 8); with the default policy there, the whole job is
stopped at the first such kill, and the build writes no last line. `--expand-environment=no` stops `systemd-run` from
rewriting `$` words in the quoted gate text; without it, `DRIVER_PID=$$` can print `DRIVER_PID=$`. The job's memory
group, and its `memory.events` file, is removed when the job ends, so read that file while the job runs, from a second
shell:

```bash
P=          # set this: the number after DRIVER_PID= in the job's .err file
cat "/sys/fs/cgroup$(cut -d: -f3 "/proc/$P/cgroup")/memory.events"   # oom_kill above 0 means a memory kill
```

The block above only defines `run_stage`. Start one stage per command, and read its end (below) before you type the
next:

```bash
run_stage g
```

Then `run_stage f`, and after that `run_stage t`, each only when the stage before has ended as described here.

How each job should end (read the whole lines, not a prefix): exit code 0; one `SAFE_TO_DEALLOCATE=YES ...` line;
for g and f, `STOP_REASON=STOP_AFTER_G` (or `_F`) and `BUILD_FOLDED=PARTIAL stop_after=g` (or `f`); for t, no
`STOP_REASON=` line, `BUILD_FOLDED=DONE manifest=...`, and `FOLDCUT=PASS` as the last line of
`out/FOLDCUT_SUMMARY.txt`. A t job run again on a finished catalog ends `BUILD_FOLDED=DONE already_complete=1`. The
line "every layer DONE" in the log comes before the final check and is not the result.

### 4.1 Build table

"Peak RAM" is the largest resident memory of any one program in that step (`/usr/bin/time`), not the page cache.
The data volume as a whole was not sampled during the build, so the "peak disk" column is not a peak of the volume.
A filled cell in it gives two measured parts, each with its label: the bytes of the catalog files stored when that
row's stage ended (earlier stages included), and the largest size of the build's scratch space that the build
program recorded for one layer in that row (it measures while steps run, so a short peak can be missed). The two
were not measured at the same moment and are not added. "Threads used" gives the setting and, after the run, the
average number of busy cores (CPU seconds divided by wall seconds).

| step | peak RAM | peak disk | threads used | wall time MEASURED (P3) | projection (not a result) |
|---|---|---|---|---|---|
| small tests and a short n=16 rehearsal | not measured | not measured | 14 | not measured | 0.5-2 h |
| **g stage, all of it** (32 layers) | 9.85 GiB | catalog files stored at the end of the stage 1.06 TB (0.96 TiB); largest scratch 2.07 TB (1.88 TiB), at layer 15 | 14 / 2.3 busy on average | 29.5 h | about 3 days |
| … g builders | 7.46 GiB | | 14 | 2.0 h | part of 11-17 h for all builders |
| … g checks I2 + row set | 9.85 GiB | | 14 set / 1.4 busy on average | 23.3 h | about 48 h (stream part) |
| … g store + verify + hash | 0.55 GiB | | 14 | 2.8 h | part of 15-25 h for all stages |
| **f stage, all of it** (32 layers) | 9.60 GiB | catalog files stored at the end of the stage 3.08 TB (2.81 TiB); largest scratch 3.83 TB (3.48 TiB), at layer 16 | 14 / 2.9 busy on average | 52.8 h (2.2 days) | about 5 days |
| … f builders | 7.17 GiB | | 14 | 3.8 h | part of 11-17 h |
| … f check I1 | 9.60 GiB | | 14 set / 1.8 busy on average | 38.7 h | 86-91 h |
| … rebuilding g inputs from the catalog | 0.51 GiB | | 14 | 1.2 h | part of 9-15 h for all stages |
| … f store + verify + hash | 0.66 GiB | | 14 | 5.5 h | part of 15-25 h |
| **t stage, all of it** (32 layers) | 9.89 GiB | catalog files stored at the end of the stage 3.64 TB (3.31 TiB); largest scratch 2.89 TB (2.63 TiB), at layer 15 | 14 / 2.5 busy on average | 49.1 h (2.0 days) | about 4 days |
| … t builders | 7.70 GiB | | 14 | 2.0 h | part of 11-17 h |
| … t checks I3, I4 + I6 | 9.89 GiB | | 14 set / 1.8 busy on average | I3 9.9 h, I4+I6 26.0 h | I4+I6 58-61 h, I3 17-18 h (stream part) |
| … rebuilding f and g inputs from the catalog | 0.62 GiB | | 14 | 3.5 h | part of 9-15 h |
| … t store + verify + hash | 0.61 GiB | | 14 | 1.5 h | part of 15-25 h |
| **whole build** | 9.89 GiB | catalog files stored at the end 3.64 TB (3.31 TiB); largest scratch 3.83 TB (3.48 TiB), at f layer 16 | | 131.4 h (5.5 days) | **256-296 h (10.7-12.3 days)** (a later caution: up to about 307 h, 12.8 days) |

Where the projections come from: a pre-run review of the build program and of two earlier runs (Claude Fable 5.2,
2026-12-02). One was the reference build on a larger server; the other was a trial held to this machine's limits
(14 threads, a 16 GiB cap, builders at 8,000 MB), which built g layers 31-16, all of f and t layers 31-16 and
matched every fingerprint. In that trial the builders peaked at 7.50-8.06 GiB of resident memory, and the disk
peaked at 5.91 TB. The projections were made for the three earlier stand-alone programs, before this build. This
build ran the merged `verify.c`, which hashes with different code, so its builder times are not comparable one to
one with those runs. On the reference build's own records, the largest "catalog so far plus that layer's scratch"
was **6.31 TB (5.74 TiB), at t layer 15**. This machine's scratch peaks at 8,000 MB of builder memory were not known
before the run and may differ. On a 7.27 TiB volume that would leave about 1.5 TiB, of which the build keeps 0.3 TiB
as its floor. Of the projected 10.7-12.3 days, the checks are about three quarters; the builders themselves are
about half a day.

### 4.2 How a finished build looks

```bash
T_OUT=$(ls /mnt/fold/work/build/t_*.out | tail -n 1); grep -E '^(BUILD_FOLDED|STOP_REASON|SAFE_TO_DEALLOCATE)=' "$T_OUT"   # BUILD_FOLDED=DONE manifest=..., no STOP_REASON
tail -n 1 /mnt/fold/b1/out/FOLDCUT_SUMMARY.txt                                               # FOLDCUT=PASS
grep -c -F 1097051278789181790036112071176579186688 /mnt/fold/b1/out/FOLDCUT_SUMMARY.txt     # 1 or more; 0 is a stop
grep -c -F 8690552978660778147480075615137911218123 /mnt/fold/b1/out/FOLDCUT_SUMMARY.txt     # 1 or more; 0 is a stop
```

`FOLDCUT_SUMMARY.txt` must show g(root) = N = **1097051278789181790036112071176579186688** and t(root) =
**8690552978660778147480075615137911218123**. Then make the catalog's three layer directories read-only:
`chmod -R a-w /mnt/fold/b1/catalog/f /mnt/fold/b1/catalog/g /mnt/fold/b1/catalog/t`.
The small file `FOLDED_UNIVERSE.txt` beside those three directories stays writable. None of the steps below
writes it.

On the P3: `BUILD_FOLDED=DONE` and `LAUNCH_END=PASS target=real stage=t`, `FOLDCUT=PASS`; `ROOT_G=EQUAL 1097051278789181790036112071176579186688`; `ROOT_T=EQUAL 8690552978660778147480075615137911218123`.

## 5. Checking that your build matches ours

Three levels, strongest last:

1. **Step A, the lists themselves.** The two published lists, `FOLDED_FILES.tsv` and `FOLDED_MANIFEST.tsv` in `runs/20261130_folded_ladders_n31/`, must
   have the sha256 values `886d15254ffca2137fed362f930f54059a61a297c26bbe360887494459bf9f70` and
   `b2564e3a8e2c2cacc0e082fb80b4c2ddba3d6b9b18cac292945d8829058c6b53` (`STEP_A=PASS`).
2. **Step B, your build's own lists.** Your build writes its own `FOLDED_FILES.tsv` (one row per file: layer, file,
   bytes, sha256, md5) and `FOLDED_MANIFEST.tsv`. Compare each with ours byte for byte (`STEP_B ...=EQUAL`).
3. **Step C, a second reading of every file (224 files).** Check that the three layer directories hold exactly the 224 listed files, besides one small store manifest each
   (no extra or missing file, nothing but plain files and directories), then hash every file again, sha256 and md5,
   and compare with our list (`REHASH_SHA256=EQUAL_224`, `REHASH_MD5=EQUAL_224`). Only when every line above printed
   its EQUAL or PASS word is the result "the same bytes". The reference run's script prints that as
   `COMPARE=EQUAL_224`.

```bash
OURS=          # set this: the runs/20261130_folded_ladders_n31 directory of your clone (it holds the two published lists)
C=/mnt/fold/work/compare; mkdir -p "$C"
cd /mnt/fold/b1/catalog
printf '%s  %s\n' 886d15254ffca2137fed362f930f54059a61a297c26bbe360887494459bf9f70 "$OURS/FOLDED_FILES.tsv" b2564e3a8e2c2cacc0e082fb80b4c2ddba3d6b9b18cac292945d8829058c6b53 "$OURS/FOLDED_MANIFEST.tsv" | sha256sum -c - && echo STEP_A=PASS   # both lists are plain text, hashed as raw bytes (no gzip step)
cmp /mnt/fold/b1/out/FOLDED_FILES.tsv    "$OURS/FOLDED_FILES.tsv"    && echo "STEP_B FOLDED_FILES.tsv=EQUAL"
cmp /mnt/fold/b1/out/FOLDED_MANIFEST.tsv "$OURS/FOLDED_MANIFEST.tsv" && echo "STEP_B FOLDED_MANIFEST.tsv=EQUAL"
find f g t ! -type d ! -type f                                                      # Step C: must print nothing
tail -n +2 "$OURS/FOLDED_FILES.tsv" | cut -f2 | LC_ALL=C sort > "$C/files.list"     # the 224 listed files
find f g t ! -type d ! -path f/f1c5_manifest.txt ! -path g/g_manifest.txt ! -path t/t_manifest.txt | LC_ALL=C sort | cmp - "$C/files.list" && echo INVENTORY=EQUAL_224
xargs -d '\n' -P 4 -n 4 sha256sum < "$C/files.list" | LC_ALL=C sort -k2 > "$C/got.sha256"
tail -n +2 "$OURS/FOLDED_FILES.tsv" | awk -F'\t' '{print $4 "  " $2}' | LC_ALL=C sort -k2 | cmp - "$C/got.sha256" && echo REHASH_SHA256=EQUAL_224
xargs -d '\n' -P 4 -n 4 md5sum < "$C/files.list" | LC_ALL=C sort -k2 > "$C/got.md5"
tail -n +2 "$OURS/FOLDED_FILES.tsv" | awk -F'\t' '{print $5 "  " $2}' | LC_ALL=C sort -k2 | cmp - "$C/got.md5" && echo REHASH_MD5=EQUAL_224
cut -f1-22 /mnt/fold/b1/out/FOLDED_MANIFEST.tsv > "$C/cols_mine.tsv" && cut -f1-22 "$OURS/FOLDED_MANIFEST.tsv" > "$C/cols_ours.tsv" && cmp "$C/cols_mine.tsv" "$C/cols_ours.tsv" && echo BUILD_RECORDS_COLS_1_22=EQUAL
```

**The build's records.** Columns 1-22 of the two `FOLDED_MANIFEST.tsv` files are each build's own records (rows,
entries, the content sha256 the build computed while building, section digests, block layout). Comparing them
(`BUILD_RECORDS_COLS_1_22=EQUAL`) says whether the two builds **recorded** the same catalog. It does not re-read the
stored bytes, so it cannot by itself say why a stored file differs.

**If a file differs.** Stop, keep the file, and check the drive's error logs. A differing file can hold the same
content (for example, compressed by a different zlib build) or different content. To learn which, decompress that
file and compare its content hash with the recorded one; until that is done, the cause is unknown. Report what you
found either way.

| check | peak RAM | peak disk | threads | wall time MEASURED (P3) | projection (not a result) |
|---|---|---|---|---|---|
| lists + `cmp` | not measured | not measured | 1 | inside the next row's figure (not measured apart) | seconds |
| second hash of all 224 files (sha256 and md5) | not measured | not measured | 4 processes | 0.6 h | 1-2 h |

Result on the P3: same bytes.

The P3's own build records name the program that built it: the first line of `UNIVERSE.txt` and every done record
carry `verify_c=` with the sha256 of the workstation's `verify.c` (section 4 says how to make that file again). On the
P3: `verify_c=f6612f598d55961b9b39cc6631ca48729a70a5f2481992fc4caf23136b71c927` (the source hash of section 3.1), `solve_fold=2cc4aec66381b576da4feca388991a42e0cd438bd8b59387ee07ea2b0df42374`.

### 5.1 What this build shows about the public code

> The folded-catalog builders and checks, built and run on the reference workstation, reproduced every published
> folded-catalog file and hash byte for byte. The workstation ran them in a `verify.c` with sha256 `f6612f59...`.
> The public `verify.c` holds the same folded-catalog section and the same dispatch line, byte for byte; its other
> modes carry later fixes, so the whole file has another sha256, and the public file itself was not run at 31
> pairs. The published files themselves were made earlier, in the cloud, by three stand-alone programs from which
> this code was merged; the differences between the two are listed in `verify.c`.

This is the same code on another machine; it is not an independent derivation.

## 6. Read-back checks on the catalog

These steps read the finished catalog and write only small logs and an index beside it. A row is filled only when
that step has run on this machine. A row with no measured time has not been run. Q5 and Q7 together test that the
folded catalog rebuilds each of the 96 original layer files with its published sha256 and md5.

| # | step | what it shows | peak RAM | peak disk | threads | wall time MEASURED (P3) | projection (not a result) |
|---|---|---|---|---|---|---|---|
| Q1 | build the reader and run its n=9 tests | the reader works on this machine | not measured | not measured | 14 | 157 s | about 5 min |
| Q2 | index all 96 layers (`--kc-fold-index ... --manifest FOLDED_MANIFEST.tsv`) | every layer decodes end to end, and its content hash, rows and bytes equal the manifest | not measured | index 1.50 GB (1.40 GiB) when the step ended | 14 | 1.2 h | 1.5-3 h |
| Q5 | canary: layers 0-7 and 24-31 of f, g and t rebuilt in memory and hashed, to test 48 original files against their published sha256 and md5, and this machine's zlib on full-size blocks | 48 of 48 original files (layers 0-7 and 24-31 of f, g and t) rebuilt in memory with their published sha256 and md5; on these layers this machine's zlib wrote the same compressed bytes as the original files | not measured | not measured | 14 | 247 s | 10-30 min |
| Q6 | one middle layer per ladder (layer 16), measured alone | the time and the bytes read for a middle layer, before Q7 | f 5.45 GiB, g 5.49 GiB, t 8.97 GiB | not measured | 14 | f 1.7 h, g 5.7 h, t 2.8 h | several hours (not projected further) |
| Q7 | all 32 layers of f, t and g rebuilt and hashed, to test all 96 original files against their published sha256 and md5, plus all 96 stats files; layers 8-15 and 17-23 are tested here for the first time | 96 of 96 original files rebuilt in memory with their published sha256 and md5 (layers 8-15 and 17-23 here for the first time on this machine; layer 16 again after Q6; layers 0-7 and 24-31 again after Q5), and the 96 stats files compared, 32 of 32 for each ladder | not measured | not measured; read bytes not measured | 14 | f 10.4 h (another job was reading the same volume during part of this run), t 18.5 h (another job was reading the same volume during part of this run), g 35.8 h | **7-9 days** (could be 4-19 days) (f 0.6-0.8, t 1.9-2.4, g 4.7-6.2 days); about 27-30 TB of reads |
| | **all checks run (the rows above that are filled)** | | | | | 76.1 h (3.2 days): rows Q1, Q2, Q5, Q6 and Q7 | the sum of the rows above |

The program that reads the catalog in steps Q2 to Q7 is one program, and Q1 builds and tests it. Its source is this
repository's `solve.c` at commit `8af5e55c8eed` with the patch `reviewer/folded/solve_unfold_hash_r5.patch` applied.
The patch file's sha256 is `71709b0074f7f3faeeca3ca0117fa231e1c10afeb0e6319a0f388e5862d95f4b`. The patched source's
sha256 is `70239389e12d2f37429f85a10a9e9b171fcf486a115a4130d1204f686231da08`. Every filled row of this table comes
from a program compiled from that source. `reviewer/folded/make_solve_unfold_hash_r5.sh` checks the base file, the
patch and the patched source against their hashes, and then compiles. The compiled program's own hash depends on
the compiler; it is recorded, not tested.

The quick query set was not run on this machine.

Q5 and Q7 need reference files that are not public yet; until they are, these two rows report our run and cannot be
repeated by a reader. Whether this machine's zlib writes the same compressed bytes as the zlib that wrote the
original f and g files was not known before Q5 ran; Q5 is that test.

Notes:
- The Q7 projection was made before Q6 ran. From Q6 the run was projected again at about 66 h (f 10.5, t 18.3, g
  36.8), also a projection.
- Reads from the volume for layer 16, MEASURED: f 0.97 TB, g 7.07 TB, t 5.55 TB, which is 3.0, 43 and 65 times that
  layer's stored bytes. Keep the catalog on the NVMe volume.
- Q7's time is not expected to depend on how much memory the machine has (section 7). It should depend on CPU speed.

### 6.1 The 1:1 check against the original ladders

After the build, the reference workstation checked the folded catalog against the original 15 TB ladders, layer by layer. The reader rebuilt each of the 96 original layer files in memory from the folded catalog and compared it with the published records of that file.

**The f ladder, 32 of 32 layers: the same bytes.** Each rebuilt file has the sha256 and md5 published for the original file in `STAGE_F_SHA256.txt` and `STAGE_F_MD5.txt`, and the content digest published in `STAGE_F_LAYERSHA.txt`. The ladder's 32 statistics files and its hash list were rebuilt and compared too.

**The g ladder, 32 of 32 layers: the same bytes.** Each rebuilt file has the sha256 and md5 published for the original file in `STAGE_G_SHA256.txt` and `STAGE_G_MD5.txt`, and the content digest published in `STAGE_G_LAYERSHA.txt`. The ladder's 32 statistics files and its hash list were rebuilt and compared too.

**The t ladder, 32 of 32 layers: the same bytes.** Each rebuilt file has the sha256 and md5 published for the original file in `STAGE_T_SHA256.txt` and `STAGE_T_MD5.txt`, and the content digest published in `STAGE_T_LAYERSHA.txt`. The ladder's 32 statistics files and its hash list were rebuilt and compared too.

All 96 rebuilt files are byte-identical to the original files, by sha256 and md5.

The hashes and sizes of the rebuilt files were also compared with older records of the original files, written when those files were hashed, uploaded or copied: 131 of 131 comparisons are equal. These older records are not in this repository, so a reader cannot repeat this comparison.

After these checks all 224 files of the folded catalog were hashed again: 224 of 224 equal the published list, so the catalog did not change while it was read.

What this does not show: it tests the stored keys and numbers, not the answers to queries. Query answers at 31 pairs are listed in section 9. Five fields of the g and t statistics files record the build run itself (threads, peak memory, clock time, host and build time); they cannot be rebuilt and were not compared.

## 7. More RAM should make the build faster (projected, not measured)

Nothing in this section was measured on this machine. It is a projection made before the run, for the earlier
stand-alone programs.

Most of the build's time is spent in its checks. Each check holds as much of one layer as fits in its memory
(`--check-mem-gb`) and then reads the whole neighbouring layer from disk. If the layer does not fit, the check
works in windows and **re-reads the neighbouring layer once per window**. With 10.5 GB the largest checks are
projected to need several dozen windows, so they would read a layer of hundreds of gigabytes that many times. Twice
the memory should mean about half the windows, and so about half the check time.

**The answers do not change.** The window size changes only how often data is re-read, never the result.

**Only the checks should speed up.** The builders, the storing and hashing, and the Q7 rebuild in section 6
should stay bound by the CPU and the disk; extra memory should barely change them (more page cache may help a
little).

PROJECTED, not measured (pre-run review, 2026-12-02). Whole build, all three stages:

| machine RAM | `--check-mem-gb` | memory cap (`MemoryMax`) | builders (`--mem-mb`) | whole build (projection, not a result) |
|---|---|---|---|---|
| 16 GB | 8 | 14G | 8000 | 321-365 h (13.4-15.2 days) |
| **16 GB (the reference)** | **10.5** | **14G** | **8000** | **256-296 h (10.7-12.3 days)** |
| 32 GB | 24 | 30G | 8000 | 142-177 h (5.9-7.4 days) |
| 64 GB | 48 | 62G | 8000 | 98-131 h (4.1-5.5 days) |
| 128 GB | 100 | 126G | 8000 | 76-108 h (3.2-4.5 days) |

- On a 16 GB machine, do not set `--check-mem-gb` above 10.5: one check can briefly use about 10% more than its
  setting while it sorts.
- The cap is the machine's nominal RAM less about 2 GiB. Keep `--mem-mb 8000` at any size, so the builders behave the same.
- 48-78 h of every row does not depend on check memory (builders, storing and hashing, rebuilding inputs, and the
  compute part of the I2 and I3 checks).
- **Always report a time together with the RAM, `--check-mem-gb`, cap and `--mem-mb` it ran with.** A time from a
  bigger machine is not a 16 GB time.

What the P3 measured at the reference settings: 131.4 h (5.5 days) (section 4.1).

## 8. What fails, and how it shows

A stop prints two lines: one with a time stamp in front, `<UTC> STOP_REASON=<NAME> ...`, and the last line
`BUILD_FOLDED=STOPPED reason=<NAME>`. The command in section 4 shows the second.

| problem | what you see | what to do |
|---|---|---|
| less free space than the start minimum at a start | the build refuses to start: `reason=DISK_START_REFUSED`, exit code 3 | free space or use a bigger volume; do not lower the start minimum |
| disk fills during the build (below the 0.3 TiB floor) | `BUILD_FOLDED=STOPPED reason=DISK_FLOOR`, exit code 5; the layer in progress is discarded | free space, then run the same command again: it resumes |
| a program needs more memory than the cap | the kernel kills it; `memory.events` in the job's cgroup shows `oom_kill` above 0 (read it while the job runs, section 4); the step fails and the build stops (`reason=BUILD_FAIL`, exit 7, or `reason=CHECK_FAIL`, exit 6) | check `--mem-mb` and `--check-mem-gb`; on 16 GB keep 8000 and 10.5 |
| `--check-mem-gb` too high, or too low for one row | too high: memory kills during a check (as above). Too low: `CHECK_MEM=REFUSED` and `reason=CHECK_MEM`, exit 6 | too high: lower it (at most 10.5 on 16 GB). Too low: one row does not fit in the setting; raise it, but not above 10.5 on 16 GB |
| a limit inside the memory-capped job is wrong (open files, user, memory cap, swap) | `SCOPE_GATE=FAIL n=...` in the job's `.err` file, exit code 90; the build program did not start | fix the limit (for open files: the hard limit must allow `ulimit -n 65536`), then run the same command |
| step timeout too short | a long check is killed and the build stops with `reason=CHECK_FAIL` (exit 6); that layer's stored files are removed | keep `--step-timeout 259200` |
| power cut, hard kill (and any restart of the machine that leaves no final line) | no final line | run the same command again. It resumes from the next layer, or it stops with one of three safe refusals: reason `DEST_INCONSISTENT` (exit 11), `RESUME_INPUT_CORRUPT` (exit 10) or `DISK_START_REFUSED` (exit 3; files of the unfinished layer are still on the volume). A refusal needs a person: do not delete anything and do not lower the start minimum |
| hang-up, Ctrl-C, TERM | `BUILD_FOLDED=STOPPED reason=SIGNAL`, exit code 15 | run the same command again; it resumes from the next layer |
| slow disk (USB, network) | the checks and step Q7 take far longer than the table; CPU is mostly idle | use NVMe |
| a different zlib (suspected) | file hashes differ while the build's records (manifest columns 1-22) are equal | the cause is not known from that alone: decompress a differing file and compare its content hash with the recorded one; record and report what you found |
| a real difference | a content hash or a 40-digit root differs, or `FOLDCUT=FAIL` | stop; report it with the logs. Do not explain it away |

## 9. Limits and caveats

- **These are this machine's times.** Another CPU, drive or kernel gives other times. The hashes, counts and
  totals must not change.
- **CPU speed is the largest unknown.** The checks keep only a few of the 14 cores busy on average (section 4.1). The
  trial machine had server cores; the P3's performance and efficiency cores may stream faster or slower. Every projection above was made
  before the P3 ran anything.
- **The 16 GB settings are a choice for 16 GB.** With more memory, use section 7's settings and label the times
  with the RAM. Do not compare a 64 GB time with a 16 GB time.
- **Projections are not results.** Only the values in the columns headed MEASURED are results.
- **What the checks prove, and what they do not.** They test that the folded catalog rebuilds the recorded 15 TB
  files (section 6, for the rows that are filled). They do not prove that the counting rules are the right rules;
  that is checked elsewhere in the project.
- **Query answers at 31 pairs: not yet measured.** The full query set was not run on this machine.
- **Same code, not an independent check.** The workstation build ran the folded-catalog section of the public
  `verify.c`, inside the file with sha256 `f6612f59...` (section 4). That section was merged from the three
  stand-alone programs that made the published files. Equal hashes show that the public code reproduces the
  published files; they are not a second, independent derivation.
- The final `SAFE_TO_DEALLOCATE=YES` record is stored and is not read back. The read-back that the gate reports is of the provisional record written just before it.
- At the end of each run the build script also stores the logs of every attempt under `--out` (each `run_*` directory
  there) with the catalog, as `runlogs/run_<id>.tar.gz`. It lists those names without quoting them. So a directory under
  `--out` that the script did not write, whose name starts with `run_` and holds a space, can be left out of that stored
  log file while the run still ends `SAFE_TO_DEALLOCATE=YES`. If `find` fails at that moment, a `run_*` file with a
  space in its name can be left out the same way, and a `run_*` symbolic link is stored as a link, without what it
  points to. The script's own run directories (`run_<date>T<time>Z_<number>`) have no space in their names and are
  stored whole. No layer file, done record or hash list is affected. Give `--out` a directory that only the build script
  writes to. The script that ran on the reference workstation has the same lines.
- The build script's stop and resume paths (section 8) have not been tested on Ubuntu 26.04 (bash 5.3, Rust coreutils)
  beyond what the workstation build itself did.
- If `CDPATH` is set in your environment, unset it first. With it set, the makers and the small test can refuse to
  start and report a control byte in a path, and a maker may have made its output folder before it refuses.
  `build_folded.sh` was not tested with `CDPATH` set.
- With `--gate-only` or `--require-done`, give `--catalog` as a path that has no `..` after a symbolic link. The first
  check and the build can then name two different folders, and the script refuses (exit 8) a catalog it would
  otherwise accept.
- A catalog folder that cannot be searched counts as a destination without `UNIVERSE.txt` (exit 8).
- In the small test: seeded check K1 compares the reader's last line after the shell drops NUL bytes. The 'nothing on
  stderr' check counts a read error on the saved file as empty. A `UNIVERSE.txt` whose first line holds the right
  `verify_c=` field followed by a second, empty one passes. No other digest passes.
- The control-byte refusal of paths in the makers and the small test relies on `tr`. If `tr` fails or is missing, a
  path is taken as clean.
- This page describes one build on one machine. Corrections are welcome.

## 10. Credits

Developed with AI assistance (Claude, Anthropic). The projections on this page are from a pre-run review by Claude
Fable 5.2. Findings by OpenAI Codex on the builders and checks are credited in `reviewer/folded/FOLDED_FORMAT.md`,
section 15.
