module NodeJS

using Pkg.Artifacts
import Base: SHA1

export nodejs_cmd, npm_cmd

function conditional_nodejs_load()
    artifact_info = artifact_meta("nodejs_app", joinpath(@__DIR__, "..", "Artifacts.toml"))

    artifact_info === nothing && return nothing

    # Official distributions retain their node-vVERSION-PLATFORM directory.
    filename = basename(first(artifact_info["download"])["url"])
    subdir = replace(filename, r"\.tar\.gz$" => "")
    return joinpath(artifact_path(SHA1(artifact_info["git-tree-sha1"])), subdir)
end

const nodejs_path = conditional_nodejs_load()

const node_exe_name = Sys.iswindows() ? "node.exe" : "node"
const node_executable_path = nodejs_path === nothing ? node_exe_name : Sys.iswindows() ? joinpath(nodejs_path, node_exe_name) : joinpath(nodejs_path, "bin", node_exe_name)
const npm_path = joinpath(artifact"npm_cli", "package")
const npm_executable_path = joinpath(npm_path, "bin", "npm-cli.js")
const npx_executable_path = joinpath(npm_path, "bin", "npx-cli.js")
const launcher_path = normpath(joinpath(@__DIR__, "..", "bin"))

# Select both executables for child processes too. Node's own bin directory
# still contains its older npm, so our launchers must precede that directory.
function node_environment(cmd::Cmd)
    nodejs_path === nothing && return cmd
    separator = Sys.iswindows() ? ';' : ':'
    path = join((launcher_path, dirname(node_executable_path), get(ENV, "PATH", "")), separator)
    return setenv(cmd, merge(ENV, Dict(
        "PATH" => path,
        "NODEJS_NODE_EXECUTABLE" => node_executable_path,
        "NODEJS_NPM_CLI" => npm_executable_path,
        "NODEJS_NPX_CLI" => npx_executable_path,
    )))
end

"""
Return the full path of the node command.
"""
function nodejs_cmd()
    return node_environment(`$node_executable_path`)
end

"""
Return a command running the separately packaged npm with the selected Node.
On platforms without a bundled Node artifact, preserve the system npm fallback.
"""
function npm_cmd()
    if nodejs_path === nothing
        return `npm`
    else
        return node_environment(`$node_executable_path $npm_executable_path`)
    end
end

end # module
