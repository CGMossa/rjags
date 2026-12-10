library(rjags)

## Unloading deactivates the module but leaves its constructor registered.
## Point the default lookup at an empty directory to exercise the same state
## as a module linked into a shared engine with no individual module file.
check.registered.module <- function() {
    empty <- tempfile("jags-modules-")
    dir.create(empty)
    settings <- options(jags.moddir = NULL)
    on.exit(options(settings))
    env <- getFromNamespace(".rjags_env", "rjags")
    original <- env$DEFAULT_MODDIR
    env$DEFAULT_MODDIR <- empty
    on.exit(env$DEFAULT_MODDIR <- original, add = TRUE)

    unload.module("diag", quiet = TRUE)
    stopifnot(!"diag" %in% list.modules())
    missing.file <- file.path(empty, paste0("diag", .Platform$dynlib.ext))
    error <- tryCatch(load.module("diag", empty, quiet = TRUE), error = conditionMessage)
    stopifnot(is.character(error), grepl(missing.file, error, fixed = TRUE))
    load.module("diag", quiet = TRUE)
    stopifnot("diag" %in% list.modules())
    load.module("diag", quiet = TRUE)
    stopifnot(sum(list.modules() == "diag") == 1L)
}
check.registered.module()
