# Task 1 — SOUL.md Canonicalization (VPS)

**Goal:** One canonical SOUL at `/root/.zeroclaw/workspace/SOUL.md`. `/root/.zeroclaw/SOUL.md` becomes a symlink to it. Upstream `/root/apps/zeroclaw/crates/robot-kit/SOUL.md` is left unchanged.

**Merge rule:** If merging content from variants, only add safety/policy language. Do NOT add anything that expands autonomy (e.g. "do X automatically", extra commands, or permissions).

---

## Commands (run on VPS as root)

**1. Show current file types and targets**

```bash
ls -l /root/.zeroclaw/SOUL.md /root/.zeroclaw/workspace/SOUL.md /root/apps/zeroclaw/crates/robot-kit/SOUL.md 2>/dev/null || true
```

**2. Ensure workspace SOUL is the content you want (canonical)**

If `/root/.zeroclaw/workspace/SOUL.md` already has the full Artis identity + Beeper send lockdown, skip to step 3. If you need to merge only safety/policy text from `/root/.zeroclaw/SOUL.md` into the workspace file, do that first (e.g. copy workspace to a backup, then edit workspace SOUL to include any missing policy lines from the other — no autonomy‑expanding content).

**3. Replace `/root/.zeroclaw/SOUL.md` with a symlink to workspace**

```bash
rm -f /root/.zeroclaw/SOUL.md
ln -s /root/.zeroclaw/workspace/SOUL.md /root/.zeroclaw/SOUL.md
```

**4. Verify symlink and integrity**

```bash
ls -l /root/.zeroclaw/SOUL.md
readlink -f /root/.zeroclaw/SOUL.md
sha256sum /root/.zeroclaw/SOUL.md /root/.zeroclaw/workspace/SOUL.md
```

Expected: `ls` shows `SOUL.md -> .../workspace/SOUL.md` (or similar); `readlink -f` prints `/root/.zeroclaw/workspace/SOUL.md`; both `sha256sum` outputs are identical (same inode, same content).

**5. Confirm permissions (zeroclaw must read)**

```bash
stat -c '%a %U:%G %n' /root/.zeroclaw/SOUL.md /root/.zeroclaw/workspace/SOUL.md
```

Do not tighten so much that the user running `zeroclaw` (e.g. root) cannot read the file.

**6. Leave upstream template untouched**

Do not edit `/root/apps/zeroclaw/crates/robot-kit/SOUL.md`. It remains the upstream template only.

---

## One-shot copy-paste block (after you’ve confirmed workspace SOUL is canonical)

```bash
rm -f /root/.zeroclaw/SOUL.md
ln -s /root/.zeroclaw/workspace/SOUL.md /root/.zeroclaw/SOUL.md
ls -l /root/.zeroclaw/SOUL.md && readlink -f /root/.zeroclaw/SOUL.md && sha256sum /root/.zeroclaw/SOUL.md /root/.zeroclaw/workspace/SOUL.md
```
