using CountryCodes
using Test

@testset "Phase 7: codelist_panel" begin
    panel = codelist_panel()
    @test panel isa NamedTuple
    @test :year in keys(panel)
    @test :cown in keys(panel)
    @test :country_name_en in keys(panel)
    n = length(panel.year)
    @test n > 0
    for v in values(panel)
        @test length(v) == n
    end
end
