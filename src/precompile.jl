@setup_workload begin
    @compile_workload begin
        # Compile the most common method instances. The codelist is already in
        # the image (see data_loading.jl); the lookups this builds inside it stay
        # valid and are kept.
        countrycode("USA", :iso3c => :cown)
        countrycode(2, :cown => :iso3c)
        countrycode(["USA", "DZA", "FRA"], :iso3c => :cown; warn = false)
        countrycode("United States", :country_name_en => :iso3c)
        countrycode(["United States", "Algeria"], :country_name_en => :iso3c;
                    warn = false)
        countrycode("USA", :iso3c => [:cown, :iso3c]; warn = false)
        countrycode(["USA", "ABW"], :iso3c => [:cown, :iso3c]; warn = false)

        standardize_name("Deutschland")
        standardize_name(["Sverige", "Deutschland"]; warn = false)

        guess_field(["USA", "CAN", "MEX"])

        add_country_codes((; iso3c = ["USA", "DZA"]), :iso3c => :cown; warn = false)
    end
    # `standardize_name` read the name dictionary. It is to be read on first use
    # in a session, not carried in the package image.
    _CLDR_LOOKUP[] = nothing
end
