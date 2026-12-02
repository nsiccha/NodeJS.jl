# Regenerate from Node's official distributions. Unix tarballs are used directly;
# Windows zip files are repacked as tarballs for Julia's artifact downloader.
# Run with Julia 1.10+: julia scripts/update_artifacts.jl 26.14.0 OUTPUT_DIR
# Publish the two generated Windows tarballs to the release named below.
using Downloads, SHA, TOML
using Pkg.Artifacts, Pkg.BinaryPlatforms
import Pkg.PlatformEngines: unpack, exe7z

version, output_dir = ARGS
mkpath(output_dir)
base = "https://nodejs.org/dist/v$version"
platforms = [
    ("linux-x64", Platform("x86_64", "linux"; libc="glibc"), "tar.gz"),
    ("linux-x64-musl", Platform("x86_64", "linux"; libc="musl"), "tar.gz"),
    ("linux-arm64", Platform("aarch64", "linux"; libc="glibc"), "tar.gz"),
    ("linux-ppc64le", Platform("powerpc64le", "linux"; libc="glibc"), "tar.gz"),
    ("linux-s390x", Platform("s390x", "linux"; libc="glibc"), "tar.gz"),
    ("darwin-x64", Platform("x86_64", "macos"), "tar.gz"),
    ("darwin-arm64", Platform("aarch64", "macos"), "tar.gz"),
    ("win-x64", Platform("x86_64", "windows"), "zip"),
    ("win-arm64", Platform("aarch64", "windows"), "zip"),
]
output = joinpath(@__DIR__, "..", "Artifacts.toml")
mktempdir() do work
    checksums = Dict(reverse(split(line)) for line in eachline(Downloads.download("$base/SHASUMS256.txt", joinpath(work, "SHASUMS256.txt"))))
    candidate = joinpath(work, "Artifacts.toml")
    # Node and npm are released independently. Rebuild only the Node entries.
    metadata = isfile(output) ? TOML.parsefile(output) : Dict{String,Any}()
    delete!(metadata, "nodejs_app")
    open(io -> TOML.print(io, metadata), candidate, "w")
    for (name, platform, extension) in platforms
        subdir = "node-v$version-$name"
        filename = "$subdir.$extension"
        expected = checksums[filename]
        url = "$base/$filename"
        archive = Downloads.download(url, joinpath(work, filename))
        actual = open(sha256, archive) |> bytes2hex
        actual == expected || error("Checksum mismatch for $url: $actual != $expected")
        hash = create_artifact() do dir
            if extension == "zip"
                run(`$(exe7z()) x $archive -o$dir -y`)
            else
                unpack(archive, dir)
            end
            isdir(joinpath(dir, subdir)) || error("Missing distribution directory: $subdir")
            executable = Sys.iswindows(platform) ? joinpath(subdir, "node.exe") : joinpath(subdir, "bin", "node")
            isfile(joinpath(dir, executable)) || error("Missing Node executable: $executable")
        end
        if extension == "zip"
            filename = "$subdir.tar.gz"
            tarball = joinpath(output_dir, filename)
            expected = archive_artifact(hash, tarball)
            url = "https://github.com/nsiccha/NodeJS.jl/releases/download/node-v$version/$filename"
        end
        bind_artifact!(candidate, "nodejs_app", hash; platform, download_info=[(url, expected)])
        println("Verified $filename: $hash")
        rm(archive)
    end
    cp(candidate, output; force=true)
end
