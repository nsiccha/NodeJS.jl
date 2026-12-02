# julia --project=scripts scripts/update_npm_artifact.jl VERSION
# Instantiate scripts/ first. VERSION may be "latest"; the stored artifact
# always uses the resolved release's immutable tarball URL and checksums.
using Downloads, SHA, Base64, JSON
using Pkg.Artifacts
import Pkg.PlatformEngines: unpack

length(ARGS) == 1 || error("Usage: update_npm_artifact.jl VERSION")
version = only(ARGS)
occursin(r"^(latest|[0-9]+\.[0-9]+\.[0-9]+)$", version) || error("Invalid npm version: $version")
output = joinpath(@__DIR__, "..", "Artifacts.toml")
mktempdir() do work
    metadata = JSON.parsefile(Downloads.download("https://registry.npmjs.org/npm/$version", joinpath(work, "release.json")))
    resolved = metadata["version"]
    version == "latest" || resolved == version || error("Unexpected npm release: $resolved")
    url = "https://registry.npmjs.org/npm/-/npm-$resolved.tgz"
    metadata["dist"]["tarball"] == url || error("Unexpected npm tarball URL")
    archive = Downloads.download(url, joinpath(work, "npm.tgz"))
    integrity = "sha512-" * base64encode(open(sha512, archive))
    integrity == metadata["dist"]["integrity"] || error("npm release integrity mismatch")
    hash = create_artifact() do dir
        unpack(archive, dir)
        pkg = JSON.parsefile(joinpath(dir, "package", "package.json"))
        pkg["name"] == "npm" && pkg["version"] == resolved || error("npm package identity mismatch")
        for entry in ("npm-cli.js", "npx-cli.js")
            isfile(joinpath(dir, "package", "bin", entry)) || error("Missing npm entry point: $entry")
        end
    end
    checksum = bytes2hex(open(sha256, archive))
    bind_artifact!(output, "npm_cli", hash; download_info=[(url, checksum)], force=true)
    println("Verified npm $resolved: tree=$hash sha256=$checksum integrity=$integrity")
end
