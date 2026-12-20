# Temporary arm64 packages

Follow the arm64 hold in MAINT-2026-12-19-dependencies.md.

- Build BusyBox 1.38.0-r13, busybox-binsh, ssl_client and sqlite-libs 3.54.1-r1 from pinned Alpine 3.25 stable recipes with upstream checksums and a temporary build key.
- Verify signed packages before installing them into an isolated arm64 candidate. Leave no custom trust keys or toolchain in the runtime. Keep the normal amd64 build and release gates unchanged.
- Require the expected installed revisions, successful health and SQLite checks, and a full Trivy scan before treating the candidate as clean. Use official packages wherever the installed revisions meet the fixed minimums. Never downgrade a newer package. Remove the fallback after Alpine catches up.

## Source and retirement

The temporary APKs in `docker/alpine-arm64` were built locally with abuild 3.18.0-r0 on native Alpine 3.25.1 aarch64. Alpine did not sign these binaries. The matching source recipes are [BusyBox](https://github.com/alpinelinux/aports/tree/6237f7c2daa1e39a746a51cc3901a4545d61e3a5/main/busybox) and [SQLite](https://github.com/alpinelinux/aports/tree/6237f7c2daa1e39a746a51cc3901a4545d61e3a5/main/sqlite). The upstream archives and patches passed the recipes' SHA-512 checks. The signing key was ephemeral. The Dockerfile pins the manifest of APKs and the public key.

BusyBox logged a date-timezone failure on a trailing Z, also present in the unmodified base and [Alpine's amd64 build](https://build.alpinelinux.org/buildlogs/build-3-25-x86_64/main/busybox/busybox-1.38.0-r13.log). SQLite's fix affects the recovery shell. The shared library is unchanged.

Once both architectures supply the fixed packages, raise the apk add minimums, delete the temporary bundle, its build mount, COPY exclusion and the corresponding tests. Rebuild without cache and verify both scans, HTTP health and SQLite writes and recovery. Release via the automatic beta, verify the published digest, then promote and deploy with a verified backup and rollback reference.
