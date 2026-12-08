using NodeJS
using Test

@testset "NodeJS" begin

    node_v = chomp(read(`$(nodejs_cmd()) -v`, String))
    npm_v = chomp(read(`$(npm_cmd()) -v`, String))

    if NodeJS.nodejs_path !== nothing
        @test node_v == "v18.16.0"
        @test npm_v == "9.5.1"

        # A script that npm runs must get the bundled Node, also when another
        # `node` comes first on the caller's PATH.
        mktempdir() do dir
            fakebin = mkpath(joinpath(dir, "fakebin"))
            if Sys.iswindows()
                write(joinpath(fakebin, "node.cmd"), "@echo WRONG_NODE\r\n@exit /b 99\r\n")
            else
                fake = joinpath(fakebin, "node")
                write(fake, "#!/bin/sh\necho WRONG_NODE\nexit 99\n")
                chmod(fake, 0o755)
            end
            write(joinpath(dir, "package.json"), """{"scripts": {"probe": "node probe.cjs"}}""")
            write(joinpath(dir, "probe.cjs"), "process.stdout.write(process.version)")

            caller_path = fakebin * (Sys.iswindows() ? ';' : ':') * ENV["PATH"]
            withenv("PATH" => caller_path) do
                cd(dir) do
                    @test read(`$(npm_cmd()) run --silent probe`, String) == node_v
                end
                @test ENV["PATH"] == caller_path
            end
        end
    end

end
