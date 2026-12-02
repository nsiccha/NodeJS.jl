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
const npm_executable_path = nodejs_path === nothing ? "npm" : Sys.iswindows() ? joinpath(nodejs_path, "node_modules", "npm", "bin", "npm-cli.js") : joinpath(nodejs_path, "lib", "node_modules", "npm", "bin", "npm-cli.js")

# npm lifecycle scripts and their child processes must use this distribution's
# Node too, even if an older system Node appears earlier on the caller's PATH.
function node_environment(cmd::Cmd)
    nodejs_path === nothing && return cmd
    separator = Sys.iswindows() ? ';' : ':'
    path = dirname(node_executable_path) * separator * get(ENV, "PATH", "")
    return setenv(cmd, merge(ENV, Dict("PATH" => path)))
end

"""
Return the full path of the node command.
"""
function nodejs_cmd()
    return node_environment(`$node_executable_path`)
end

"""
Return the full path of the npm command.
"""
function npm_cmd()
    if nodejs_path === nothing
        return `npm`
    else
        return node_environment(`$node_executable_path $npm_executable_path`)
    end
end

end # module
