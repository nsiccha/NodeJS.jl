using NodeJS
using Test

@testset "NodeJS" begin

    node_v = chomp(read(`$(nodejs_cmd()) -v`, String))
    npm_v = chomp(read(`$(npm_cmd()) -v`, String))

    if NodeJS.nodejs_path !== nothing
        @test node_v == "v26.14.0"
        @test npm_v == "12.2.3"

        mktempdir() do dir
            # A caller's incompatible Node must never leak into npm scripts.
            fakebin = mkpath(joinpath(dir, "bin"))
            if !Sys.iswindows()
                for tool in ("node", "npm", "npx")
                    fake = joinpath(fakebin, tool)
                    write(fake, "#!/bin/sh\necho WRONG_RUNTIME\nexit 99\n")
                    chmod(fake, 0o755)
                end
            else
                for tool in ("node", "npm", "npx")
                    write(joinpath(fakebin, tool * ".cmd"), "@echo WRONG_RUNTIME\r\n@exit /b 99\r\n")
                end
            end
            write(joinpath(dir, "package.json"), """
                {"scripts":{"probe":"node probe.cjs","fail":"node -e \\\"process.exit(7)\\\""}}
                """)
            write(joinpath(dir, "probe.cjs"), raw"""
                const cp = require('node:child_process');
                const opts = {encoding: 'utf8', shell: process.platform === 'win32'};
                const versions = ['npm', 'npx'].map(tool => cp.execFileSync(tool, ['--version'], opts).trim());
                process.stdout.write([process.version, ...versions, ...process.argv.slice(2)].join('|'));
                """)
            previous_path = get(ENV, "PATH", "")
            previous_node = get(ENV, "NODEJS_NODE_EXECUTABLE", nothing)
            previous_npm = get(ENV, "NODEJS_NPM_CLI", nothing)
            withenv("PATH" => fakebin * (Sys.iswindows() ? ';' : ':') * previous_path) do
                cd(dir) do
                    expected = join((node_v, npm_v, npm_v, "two words", "dollar\$literal"), '|')
                    @test read(`$(npm_cmd()) run --silent probe -- $("two words") $("dollar\$literal")`, String) == expected
                    @test read(`$(nodejs_cmd()) probe.cjs $("two words") $("dollar\$literal")`, String) == expected
                    @test run(ignorestatus(`$(npm_cmd()) run --silent fail`)).exitcode == 7
                end
            end
            @test get(ENV, "PATH", "") == previous_path
            @test get(ENV, "NODEJS_NODE_EXECUTABLE", nothing) == previous_node
            @test get(ENV, "NODEJS_NPM_CLI", nothing) == previous_npm
        end

        if !Sys.iswindows()
            # Command paths are quoted even when the package was installed in
            # a directory containing spaces. Load the same unedited source.
            mktempdir() do dir
                linked = joinpath(dir, "package with spaces")
                symlink(dirname(@__DIR__), linked)
                mod = Module(gensym(:NodeJSPathTest))
                Base.include(mod, joinpath(linked, "src", "NodeJS.jl"))
                spaced = mod.NodeJS
                command = Base.invokelatest(spaced.nodejs_cmd)
                @test read(`$command -p $("require('child_process').execFileSync('npm', ['--version'], {encoding:'utf8'}).trim()")`, String) == npm_v * "\n"
            end
        end
    end

end
