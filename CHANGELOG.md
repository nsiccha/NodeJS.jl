# Changelog

## 2.0.3

- Make the bundled Node 26.14.0 start on Windows. Our repacked Windows archives did not mark `node.exe` and its `.cmd` scripts as executable, so every command failed there with `permission denied (EACCES)`. The new archives have the same contents with that mark. The artifact updater sets it, and stops when any platform's Node lacks it.

## 2.0.2

- Package npm 12.2.3 independently of Node 26.14.0, using the npm registry's verified release archive without changing shared Node artifacts.
- Keep nested npm and npx commands on the selected pair, even when Node's bundled npm or an older system installation is on PATH.
- Add a checksum-verifying npm artifact updater and preserve npm metadata when regenerating Node artifacts. Unsupported Node platforms retain the existing system-runtime fallback.

## 2.0.1

- Bundle Node 26.14.0 with npm 11.21.3 using checksum-verified official distributions.
- Keep npm and its lifecycle scripts on the bundled Node even when PATH contains an older runtime; invoke npm's JavaScript entry point directly on Windows too.
- Add native Linux aarch64 and s390x, macOS aarch64, and Windows aarch64 artifacts. Node 26 no longer distributes 32-bit Windows or ARMv7 binaries; those platforms use the existing system-runtime fallback.
- Add a reproducible artifact metadata generator. Unix archives come directly from nodejs.org; Windows archives are repacked for Julia's tar-based artifact installer.
