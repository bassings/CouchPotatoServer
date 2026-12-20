# Temporary arm64 packages

Follow the arm64 hold in MAINT-2026-12-19-dependencies.md.

- Build BusyBox 1.38.0-r13, busybox-binsh, ssl_client and sqlite-libs 3.54.1-r1 from pinned Alpine 3.25 stable recipes with upstream checksums and a temporary build key.
- Verify signed packages before installing them into an isolated arm64 candidate. Leave no custom trust keys or toolchain in the runtime. Keep the normal amd64 build and release gates unchanged.
- Require the expected installed revisions, successful health and SQLite checks, and a full Trivy scan before treating the candidate as clean. Use official packages wherever the installed revisions meet the fixed minimums. Never downgrade a newer package. Remove the fallback after Alpine catches up.

## Source and retirement

On arm64, the builder runs `scripts/build-alpine-fixes.sh` when official packages fall short. It verifies the SHA-256 of the pinned Alpine 3.25 recipe archive before extraction. The matching source recipes are [BusyBox](https://github.com/alpinelinux/aports/tree/6237f7c2daa1e39a746a51cc3901a4545d61e3a5/main/busybox) and [SQLite](https://github.com/alpinelinux/aports/tree/6237f7c2daa1e39a746a51cc3901a4545d61e3a5/main/sqlite). The upstream archives and patches passed the recipes' SHA-512 checks. The private signing key stays on an in-memory filesystem. Only the public key and four packages are mounted for offline installation.

With apk-tools 3.0.12-r0, the installed-package check rejected BusyBox r9 against r10 and r13, accepted r13 against both floors and rejected SQLite r0 against r1.

BusyBox logged a date-timezone failure on a trailing Z, also present in the unmodified base and [Alpine's amd64 build](https://build.alpinelinux.org/buildlogs/build-3-25-x86_64/main/busybox/busybox-1.38.0-r13.log). SQLite's fix affects the recovery shell. The shared library is unchanged.

Once both architectures supply the fixed packages, raise the apk add minimums, delete the build script, both temporary build steps and the corresponding tests. Rebuild without cache and verify both scans, HTTP health and SQLite writes and recovery. Release via the automatic beta, verify the published digest, then promote and deploy with a verified backup and rollback reference.

## Native beta build

Run 50593203806 failed the BusyBox process ID test under arm64 emulation. Run the beta job on native arm64 while the fallback is required. Register amd64 emulation before Buildx, keep the amd64 HTTP smoke test and scan both published architectures by digest. Check that both package recipes finish without disabling tests.
