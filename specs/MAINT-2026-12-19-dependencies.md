# Dependency refresh, 19 December 2026

Follow MAINT-2026-11-05-dependencies.md. Started at 1a1870bc6 and rebased onto 6517a294f after overlapping updates merged.

- Resolve fresh Python 3.15 and npm installs. Assess major releases and record remaining holds against actual constraints.
- Check action pins and Alpine base digest. Preserve security floors and audit resolved graphs and runtime image.
- Verify affected integrations and run make verify. Keep the shared environment unchanged.

## Decisions

- Seven runtime pins and Ruff remain in the requirements diff after the rebase. The paired pyOpenSSL 26.5.1 and cryptography 51.0.1 resolve on CPython 3.15, create a TLS client context and install on Alpine arm64. The [51.0.1 changelog](https://github.com/pyca/cryptography/blob/51.0.1/CHANGELOG.rst) includes two Fernet regression fixes.
- Hold pymediainfo 8.0.0. Direct parsing worked, but KnowIt 0.8.1 calls MediaInfo._get_library_paths with a positional argument that 8 no longer accepts. Initialising the provider raises TypeError. With 7.0.1, KnowIt read the correct 128 by 96 dimensions from a generated MP4. Retry when KnowIt supports the new signature.
- Take six npm development updates and three override updates. Keep Vitest and coverage matched. TypeScript 7.1.2 adds android-arm64 to the platform set. Preserve the separate TypeScript 6 API. The original baseline had npm audit findings for cross-spawn and minimatch. The refreshed tree audits clean. Keep the Stryker override scoped to core.
- Take pip 26.3.1 in the builder and the new Python 3.15 Alpine index in both stages. Update the Claude action to v1.0.298 for [dependency fixes and safer defaults](https://github.com/anthropics/claude-code-action/compare/v1.0.296...v1.0.298). Fork reviews are already excluded. Other workflow actions and Gitleaks remain on current release lines.

## Upgrade paths and estimated effort

Estimates are engineering time once compatible releases exist. They exclude upstream waits and unattended test runs. Each group shares one estimate. Packages with multiple parents need compatible releases from all the parents listed below.

| Group | Upgrade path and checks | Effort |
| --- | --- | --- |
| Alpine arm64 | Recheck Alpine 3.25 main for busybox, busybox-binsh and ssl_client 1.38.0-r13 or later and sqlite-libs 3.54.1-r1 or later. Rebuild both architectures without layer cache, raise the minimums once available on both, exercise startup and SQLite and repeat full Trivy scans. Block release until clean. | 1 to 2 hours |
| MediaInfo | Upgrade KnowIt and pymediainfo together after provider discovery supports v8. Verify generated video dimensions, invalid inputs, scanner and subtitle flows on macOS and Alpine. A local KnowIt patch using the os_is_nt keyword passed the provider tests on both versions. It has not been published. | 2 to 4 hours |
| Stryker | Move core and runner together when their instrumenter, prompts and command dependencies accept the versions below. Check file selection, ignores, invalid mutation ranges, the arithmetic canary and report parsing. For cross-spawn 8, wait for execa support. The current 7.1.2 passed npm audit. | 3 to 6 hours |
| Vitest | Upgrade Vitest and coverage-v8 together with a compatible Stryker runner. Refresh magicast, Babel and PostCSS through their parents. Check tests, coverage and mutation discovery. | 2 to 4 hours |
| Lighthouse | Refresh Lighthouse, Puppeteer and chrome-launcher through compatible parent releases. Keep protocol versions matched to their consumers. Check launch, all 12 audits, output and policy tests. | 2 to 4 hours |
| TypeScript | Keep the TypeScript 6 API alias until the native API supports the trap checker. Port the symbol and data-flow analysis, run the trap fixtures and both compiler contracts, then remove the compatibility package. | 1 to 3 days |
| Source maps | The published latest tag is older than the installed prerelease. Revisit when the parent accepts a newer stable release and check mutation source locations. | 30 minutes within Stryker |

## Installed npm holds

After npm update and npm ci, npm outdated --all and Arborist identified these installed locations. The last column lists the blocking constraints. Absent optional packages are excluded.

| Package | Installed | Latest | Group | Reason |
| --- | --- | --- | --- | --- |
| @babel/core | 8.0.10 | 8.1.9 | Stryker | @stryker-mutator/instrumenter 10.2.0 ~8.0.0 |
| @babel/generator | 8.0.10 | 8.1.9 | Stryker | @stryker-mutator/instrumenter 10.2.0 ~8.0.0 |
| @babel/helper-string-parser | 7.29.20 | 8.1.8 | Vitest | @babel/types 7.29.20 ^7.29.20 |
| @babel/helper-validator-identifier | 7.29.20 | 8.1.8 | Vitest | @babel/types 7.29.20 ^7.29.20 |
| @babel/parser | 7.29.21 | 8.1.9 | Vitest | magicast 0.5.5 ^7.29.7 |
| @babel/parser | 8.0.10 | 8.1.9 | Stryker | @stryker-mutator/instrumenter 10.2.0 ~8.0.0 |
| @babel/plugin-proposal-decorators | 8.0.2 | 8.1.7 | Stryker | @stryker-mutator/instrumenter 10.2.0 ~8.0.0 |
| @babel/preset-react | 8.0.1 | 8.1.5 | Stryker | @stryker-mutator/instrumenter 10.2.0 ~8.0.0 |
| @babel/preset-typescript | 8.0.7 | 8.1.8 | Stryker | @stryker-mutator/instrumenter 10.2.0 ~8.0.0 |
| @babel/traverse | 8.0.10 | 8.1.8 | Stryker | @stryker-mutator/instrumenter 10.2.0 ~8.0.4 |
| @babel/types | 7.29.20 | 8.1.8 | Vitest | @babel/parser 7.29.21 ^7.29.20, magicast 0.5.5 ^7.29.7 |
| @inquirer/ansi | 2.1.2 | 3.0.0 | Stryker | @inquirer/checkbox 5.3.2 ^2.1.2, @inquirer/core 12.1.2 ^2.1.2, @inquirer/password 5.3.2 ^2.1.2, @inquirer/select 5.3.2 ^2.1.2 |
| @inquirer/checkbox | 5.3.2 | 7.0.1 | Stryker | @inquirer/prompts 8.8.2 ^5.3.2 |
| @inquirer/confirm | 6.4.2 | 8.0.1 | Stryker | @inquirer/prompts 8.8.2 ^6.4.2 |
| @inquirer/core | 12.1.2 | 14.0.1 | Stryker | @inquirer/checkbox 5.3.2 ^12.1.2, @inquirer/confirm 6.4.2 ^12.1.2, @inquirer/editor 5.5.1 ^12.1.2, @inquirer/expand 5.2.2 ^12.1.2, @inquirer/input 5.2.2 ^12.1.2, @inquirer/number 4.3.2 ^12.1.2, @inquirer/password 5.3.2 ^12.1.2, @inquirer/rawlist 5.4.2 ^12.1.2, @inquirer/search 4.4.2 ^12.1.2, @inquirer/select 5.3.2 ^12.1.2 |
| @inquirer/editor | 5.5.1 | 7.0.1 | Stryker | @inquirer/prompts 8.8.2 ^5.5.1 |
| @inquirer/expand | 5.2.2 | 7.0.1 | Stryker | @inquirer/prompts 8.8.2 ^5.2.2 |
| @inquirer/external-editor | 3.1.2 | 5.0.0 | Stryker | @inquirer/editor 5.5.1 ^3.1.2 |
| @inquirer/figures | 2.1.1 | 3.0.0 | Stryker | @inquirer/checkbox 5.3.2 ^2.1.1, @inquirer/core 12.1.2 ^2.1.1, @inquirer/search 4.4.2 ^2.1.1, @inquirer/select 5.3.2 ^2.1.1 |
| @inquirer/input | 5.2.2 | 7.0.1 | Stryker | @inquirer/prompts 8.8.2 ^5.2.2 |
| @inquirer/number | 4.3.2 | 6.0.1 | Stryker | @inquirer/prompts 8.8.2 ^4.3.2 |
| @inquirer/password | 5.3.2 | 7.0.1 | Stryker | @inquirer/prompts 8.8.2 ^5.3.2 |
| @inquirer/prompts | 8.8.2 | 10.0.1 | Stryker | @stryker-mutator/core 10.2.0 ^8.0.0 |
| @inquirer/rawlist | 5.4.2 | 7.0.1 | Stryker | @inquirer/prompts 8.8.2 ^5.4.2 |
| @inquirer/search | 4.4.2 | 6.0.1 | Stryker | @inquirer/prompts 8.8.2 ^4.4.2 |
| @inquirer/select | 5.3.2 | 7.0.1 | Stryker | @inquirer/prompts 8.8.2 ^5.3.2 |
| @inquirer/type | 4.3.2 | 5.1.0 | Stryker | @inquirer/checkbox 5.3.2 4.3.2, @inquirer/confirm 6.4.2 4.3.2, @inquirer/core 12.1.2 4.3.2, @inquirer/editor 5.5.1 4.3.2, @inquirer/expand 5.2.2 4.3.2, @inquirer/input 5.2.2 4.3.2, @inquirer/number 4.3.2 4.3.2, @inquirer/password 5.3.2 4.3.2, @inquirer/rawlist 5.4.2 4.3.2, @inquirer/search 4.4.2 4.3.2, @inquirer/select 5.3.2 4.3.2 |
| @jridgewell/gen-mapping | 0.4.0-beta.0 | 0.3.13 | Source maps | Latest tag is older |
| @sec-ant/readable-stream | 0.4.1 | 0.7.1 | Stryker | get-stream 9.0.1 ^0.4.1 |
| @types/jsesc | 2.5.1 | 3.0.3 | Stryker | @babel/generator 8.0.10 ^2.5.0 |
| @typescript/old | 6.0.3 | 7.1.2 | TypeScript | @typescript/typescript6 6.0.2 npm:typescript@^6 |
| angular-html-parser | 10.11.0 | 10.13.0 | Stryker | @stryker-mutator/instrumenter 10.2.0 ~10.11.0 |
| ansi-regex | 5.0.1 | 6.6.0 | Lighthouse | strip-ansi 6.0.1 ^5.0.1 |
| ansi-styles | 6.2.3 | 7.0.0 | Lighthouse | wrap-ansi 9.0.2 ^6.2.1 |
| balanced-match | 4.0.4 | 5.0.2 | Stryker | brace-expansion 5.1.6 ^4.0.2 |
| chalk | 5.6.2 | 6.0.1 | Stryker | @stryker-mutator/core 10.2.0 ~5.6.0 |
| chromium-bidi | 157.0.8090-0 | 162.0.8225-0 | Lighthouse | puppeteer-core 26.3.0 157.0.8090-0 |
| commander | 14.0.3 | 15.1.0 | Stryker | @stryker-mutator/core 10.2.0 ~14.0.0 |
| cross-spawn | 7.1.2 | 8.0.0 | Stryker | execa 9.6.1 ^7.0.6 |
| devtools-protocol | 0.0.1756183 | 0.0.1777173 | Lighthouse | puppeteer-core 26.3.0 0.0.1756183 |
| devtools-protocol | 0.0.1774225 | 0.0.1777173 | Lighthouse | lighthouse 13.9.1 0.0.1774225 |
| emoji-regex | 10.6.0 | 11.0.0 | Stryker, Lighthouse | @stryker-mutator/core 10.2.0 ~10.6.0, string-width 7.2.0 ^10.3.0 |
| es-module-lexer | 2.3.2 | 3.0.6 | Vitest | vitest 5.1.2 ^2.3.2 |
| escape-string-regexp | 4.0.0 | 5.0.0 | Lighthouse | chrome-launcher 1.2.3 ^4.0.0 |
| execa | 9.6.1 | 10.2.1 | Stryker | @stryker-mutator/core 10.2.0 ~9.6.0 |
| fast-uri | 3.1.9 | 4.2.4 | Stryker | ajv 8.20.0 ^3.0.1 |
| http-link-header | 1.1.4 | 2.0.0 | Lighthouse | lighthouse 13.9.1 1.1.4 |
| is-docker | 2.2.1 | 4.0.0 | Lighthouse | is-wsl 2.2.0 ^2.0.0 |
| is-wsl | 2.2.0 | 3.1.1 | Lighthouse | chrome-launcher 1.2.3 ^2.2.0 |
| isexe | 2.0.0 | 4.0.0 | Stryker | which 2.0.2 ^2.0.0 |
| js-md4 | 0.3.2 | 0.5.0 | Stryker | typed-rest-client 2.3.1 ^0.3.2 |
| mutation-testing-elements | 3.8.4 | 3.9.0 | Stryker | @stryker-mutator/core 10.2.0 3.8.4 |
| mutation-testing-metrics | 3.8.4 | 3.9.0 | Stryker | @stryker-mutator/api 10.2.0 3.8.4, @stryker-mutator/core 10.2.0 3.8.4 |
| mutation-testing-report-schema | 3.8.4 | 3.9.0 | Stryker | @stryker-mutator/api 10.2.0 3.8.4, @stryker-mutator/core 10.2.0 3.8.4, mutation-testing-metrics 3.8.4 3.8.4 |
| mute-stream | 3.0.0 | 4.0.0 | Stryker | @inquirer/core 12.1.2 ^3.0.0 |
| nanoid | 3.3.20 | 6.0.2 | Vitest | postcss 8.5.35 ^3.3.20 |
| parse-ms | 4.0.0 | 5.0.0 | Stryker | pretty-ms 9.3.1 ^4.0.0 |
| path-key | 3.1.1 | 4.0.0 | Stryker | cross-spawn 7.1.2 ^3.1.0 |
| pretty-ms | 9.3.1 | 10.0.0 | Stryker | execa 9.6.1 ^9.2.0 |
| robots-parser | 3.0.1 | 3.1.2 | Lighthouse | lighthouse 13.9.1 3.0.1 |
| shebang-regex | 3.0.0 | 4.0.0 | Stryker | shebang-command 2.0.0 ^3.0.0 |
| source-map | 0.7.6 | 0.8.0 | Stryker | @stryker-mutator/core 10.2.0 ~0.7.4 |
| string-width | 7.2.0 | 9.0.0 | Lighthouse | cliui 9.0.1 ^7.2.0 |
| string-width | 7.2.0 | 9.0.0 | Lighthouse | wrap-ansi 9.0.2 ^7.0.0 |
| string-width | 8.3.0 | 9.0.0 | Lighthouse | yargs 18.2.1 ^8.2.1 |
| strip-ansi | 6.0.1 | 8.0.0 | Lighthouse | enquirer 2.4.1 ^6.0.1 |
| strip-ansi | 7.2.0 | 8.0.0 | Lighthouse | cliui 9.0.1 ^7.1.0, string-width 7.2.0 ^7.1.0 |
| strip-ansi | 7.2.0 | 8.0.0 | Lighthouse | string-width 7.2.0 ^7.1.0, wrap-ansi 9.0.2 ^7.1.0 |
| strip-ansi | 7.2.0 | 8.0.0 | Lighthouse | string-width 8.3.0 ^7.1.2 |
| tslib | 2.8.1 | 2.9.1 | Stryker | @stryker-mutator/api 10.2.0 ~2.8.0, @stryker-mutator/core 10.2.0 2.8.1, @stryker-mutator/instrumenter 10.2.0 2.8.1, @stryker-mutator/vitest-runner 10.2.0 ~2.8.0 |
| type-fest | 5.10.0 | 6.0.3 | Lighthouse | dot-prop 10.2.0 ^5.0.0 |
| typed-rest-client | 2.3.1 | 3.1.3 | Stryker | @stryker-mutator/core 10.2.0 ~2.3.0 |
| undici-types | 8.9.0 | 8.14.1 | Stryker, Vitest, Lighthouse | @types/node 26.6.12 ~8.9.0 |
| unicorn-magic | 0.3.0 | 0.4.1 | Stryker | npm-run-path 6.0.0 ^0.3.0 |
| which | 2.0.2 | 7.0.0 | Stryker | cross-spawn 7.1.2 ^2.0.1 |
| why-is-node-running | 3.2.1 | 3.2.3 | Vitest | vitest 5.1.2 3.2.1 |
| wrap-ansi | 9.0.2 | 11.0.0 | Lighthouse | cliui 9.0.1 ^9.0.0 |
| y18n | 5.0.8 | 6.0.0 | Lighthouse | yargs 18.2.1 ^5.0.5 |
| yargs-parser | 22.0.0 | 22.0.1 | Lighthouse | lighthouse 13.9.1 22.0.0 |

## Local image verification before the rebase

Both images passed startup, health, HTTP, runtime pin checks, SQLite write and read, filename parsing, password verification and TLS context creation. Trivy scanned all severities including unfixed findings.

| Platform | Local image ID | Result |
| --- | --- | --- |
| linux/amd64 | `sha256:fb13d2bb2668feefcf7d166a2c0010039a29bb770f0e6279f812d9129c624edd` | Clean |
| linux/arm64 | `sha256:62d11eab50cf447893af5ebdcbd2d3a60c57f6a669ed0e3fa68c85bbdad5c00f` | Release blocked, 4 high, 6 medium and 3 low findings |

The 13 findings cover five CVEs. BusyBox 1.38.0-r9, busybox-binsh and ssl_client account for CVE-2025-60876, CVE-2026-124747, CVE-2026-38753 and CVE-2026-38755. SQLite 3.54.1-r0 accounts for CVE-2026-119586. The [Alpine 3.25 advisory database](https://secdb.alpinelinux.org/v3.25/main.json) lists fixes. The signed aarch64 package index still offered only the affected revisions. Requiring the fixed revisions failed the arm64 build. The Dockerfile requests upgrades on both architectures, and the release scans remain in force.
