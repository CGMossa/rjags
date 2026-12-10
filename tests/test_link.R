library(rjags)

check.links <- function(directory, expected) {
    previous <- setwd(directory)
    on.exit(setwd(previous))
    ## Build a downstream shared object through R's normal Makevars and linker.
    ## Both libraries must supply a real symbol, even on linkers using --as-needed.
    keys <- c("CPPFLAGS", "CXXFLAGS", "LIBS")
    flags <- vapply(keys, pkg.compile.flags, character(1L), print = FALSE)
    writeLines(paste0("PKG_", keys, " = ", flags),
               if (.Platform$OS.type == "windows") "Makevars.win" else "Makevars")
    writeLines(c("#include <cstdio>", "#include <version.h>", "#include <JRmath.h>",
                 'extern "C" void probe(int *version, double *value) {',
                 '  std::sscanf(jags_version(), "%d.%d.%d", version, version+1, version+2);',
                 "  *value = dnorm(0., 0., 1., 0);", "}"), "probe.cc")
    ## R CMD check sets R_TESTS to a file relative to its tests directory.
    startup <- Sys.getenv("R_TESTS", unset = NA_character_)
    if (!is.na(startup)) {
        Sys.unsetenv("R_TESTS")
        on.exit(Sys.setenv(R_TESTS = startup), add = TRUE)
    }
    windows <- .Platform$OS.type == "windows"
    cmd <- file.path(R.home("bin"), if (windows) "Rcmd.exe" else "R")
    args <- c(if (!windows) "CMD", "SHLIB", "probe.cc")
    status <- system2(cmd, args, stdout = "probe-build.log", stderr = "probe-build.log")
    probe.path <- paste0("probe", .Platform$dynlib.ext)
    if (status || !file.exists(probe.path))
        stop(paste(readLines("probe-build.log"), collapse = "\n"))
    dll <- dyn.load(probe.path)
    result <- .C(getNativeSymbolInfo("probe", dll), version = integer(3L), value = double(1L))
    stopifnot(paste(result$version, collapse = ".") == expected,
              isTRUE(all.equal(result$value, dnorm(0))))
    if (Sys.info()[["sysname"]] == "Darwin") {
        wrapper <- getLoadedDLLs()[["rjags"]][["path"]]
        linked <- function(path) sub(" \\(compatibility version.*", "",
                                     trimws(system2("otool", c("-L", shQuote(path)), stdout = TRUE)[-1L]))
        wrapper.lib <- grep("/libjags\\.", linked(wrapper), value = TRUE)
        probe.libs <- linked(probe.path)
        stopifnot(length(wrapper.lib) == 1L, wrapper.lib %in% probe.libs,
                  grepl("libjrmath[.]a['\"]?$", flags[["LIBS"]]) ||
                      any(grepl("/libjrmath\\.", probe.libs)))
        writeLines(c(wrapper, wrapper.lib, probe.path, probe.libs), "probe-linkage.log")
    }
    dyn.unload(dll[["path"]])
}

directory <- Sys.getenv("RJAGS_LINK_TEST_DIR")
if (!nzchar(directory)) {
    directory <- tempfile("rjags-link-")
    dir.create(directory)
}
check.links(directory, Sys.getenv("EXPECTED_JAGS", as.character(jags.version())))
