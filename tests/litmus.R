library(rjagslitmus)
version <- check_jags()
cat("Passed with JAGS", as.character(version), "\n")

## On macOS, both binaries must name the same engine even when the user's
## Makevars places a different JAGS installation first on the linker path.
if (Sys.info()[["sysname"]] == "Darwin") {
    engine <- function(package) {
        dll <- getLoadedDLLs()[[package]][["path"]]
        linked <- system2("otool", c("-L", shQuote(dll)), stdout = TRUE)[-1L]
        sub(" \\(compatibility version.*", "", trimws(grep("/libjags[.]", linked, value = TRUE)))
    }
    wrapper <- engine("rjags")
    stopifnot(length(wrapper) == 1L, identical(engine("rjagslitmus"), wrapper))
}
