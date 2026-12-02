# NodeJS

[![Project Status: Active - The project has reached a stable, usable state and is being actively developed.](http://www.repostatus.org/badges/latest/active.svg)](http://www.repostatus.org/#active)
[![codecov.io](http://codecov.io/github/davidanthoff/NodeJS.jl/coverage.svg?branch=master)](http://codecov.io/github/davidanthoff/NodeJS.jl?branch=master)

## Overview

This package installs a private copy of [Node.js](https://nodejs.org/en/) for use in julia packages. The package only exports two functions:

``nodejs_cmd()`` returns the full path of the node command.
``npm_cmd()`` returns the full path of the npm command.

The return value of both functions can be interpolated directly into julia ``Cmd`` instances.

On supported artifact platforms, Node and npm are installed automatically and
versioned independently. Commands returned by either function also select that
pair for child `node`, `npm` and `npx` processes, without changing Julia's `ENV`
or the installed Node distribution. Platforms without a Node artifact retain
the system Node/npm fallback.

## Updating the packaged tools

Run the Node artifact generator as documented in `scripts/update_artifacts.jl`.
To update npm independently, instantiate the maintenance environment and run:

```sh
julia --project=scripts -e 'using Pkg; Pkg.instantiate()'
julia --project=scripts scripts/update_npm_artifact.jl latest
```

The updater verifies the release's SHA-512 integrity, then records its exact
versioned registry URL, SHA-256 download checksum and artifact tree hash.
It preserves the Node entries. Update the version assertion in `test/runtests.jl`,
test the pair, and commit the metadata and release notes together. Builds use
that committed release; they do not query `latest` at runtime.
