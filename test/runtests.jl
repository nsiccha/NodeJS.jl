using NodeJS
using Test

@testset "NodeJS" begin

    node_v = chomp(read(`$(nodejs_cmd()) -v`, String))
    npm_v = chomp(read(`$(npm_cmd()) -v`, String))

    if NodeJS.nodejs_path !== nothing
        @test node_v == "v26.14.0"
        @test npm_v == "11.21.3"

        mktempdir() do dir
            # A caller's incompatible Node must never leak into npm scripts.
            fakebin = mkpath(joinpath(dir, "bin"))
            if !Sys.iswindows()
                fake = joinpath(fakebin, "node")
                write(fake, "#!/bin/sh\necho WRONG_NODE\nexit 99\n")
                chmod(fake, 0o755)
            end
            write(joinpath(dir, "package.json"), """
                {"scripts":{"probe":"node probe.cjs","fail":"node -e \\\"process.exit(7)\\\""}}
                """)
            write(joinpath(dir, "probe.cjs"), "process.stdout.write(process.version)")
            previous_path = get(ENV, "PATH", "")
            withenv("PATH" => fakebin * (Sys.iswindows() ? ';' : ':') * previous_path) do
                cd(dir) do
                    @test read(`$(npm_cmd()) run --silent probe`, String) == node_v
                    @test_throws ProcessFailedException run(`$(npm_cmd()) run --silent fail`)
                end
            end
            @test get(ENV, "PATH", "") == previous_path
        end
    end

end
