# Changelog

## 2.0.1

- Bundle Node 26.14.0 with npm 11.21.3 using checksum-verified official distributions.
- Keep npm and its lifecycle scripts on the bundled Node even when PATH contains an older runtime; invoke npm's JavaScript entry point directly on Windows too.
- Add native Linux aarch64 and s390x, macOS aarch64, and Windows aarch64 artifacts. Node 26 no longer distributes 32-bit Windows or ARMv7 binaries; those platforms use the existing system-runtime fallback.
- Add a reproducible artifact metadata generator. Unix archives come directly from nodejs.org; Windows archives are repacked for Julia's tar-based artifact installer.
