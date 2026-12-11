## Recorded when R prepares the installed package's lazy-load database.
.built_with <- rjags::pkg.compile.flags("ALL")

check_jags <- function() {
    name <- "rjagslitmus"
    if (name %in% rjags::list.modules())
        stop("Run the check in a session where rjagslitmus is inactive.")
    stopifnot(rjags::jags.version() == .built_with$JAGS_VERSION)

    ## First load the package DLL, then reactivate its registered module by name.
    rjags::load.pkg.module(name, bin.compat = .built_with, quiet = TRUE)
    on.exit(if (name %in% rjags::list.modules())
        rjags::unload.module(name, quiet = TRUE), add = TRUE)
    stopifnot(name %in% rjags::list.modules())
    rjags::unload.module(name, quiet = TRUE)
    stopifnot(!name %in% rjags::list.modules())
    old <- options(jags.moddir = NULL)
    on.exit(options(old), add = TRUE)
    rjags::load.module(name, quiet = TRUE)

    code <- textConnection("model { x ~ dnorm(0, 1); density <- litmus.dnorm(x) }")
    on.exit(close(code), add = TRUE)
    initial <- lapply(1:2, function(i)
        list(.RNG.name = "base::Mersenne-Twister", .RNG.seed = 100L + i))
    model <- rjags::jags.model(code, inits = initial, n.chains = 2L,
                               n.threads = 2L, n.adapt = 0L, quiet = TRUE)
    ptr <- model$ptr()
    threads <- nthread(model)
    stopifnot(threads %in% c(1L, 2L))
    nthread(model) <- 1L
    stopifnot(nthread(model) == 1L, identical(ptr, model$ptr()))
    nthread(model) <- 2L
    stopifnot(nthread(model) == threads, identical(ptr, model$ptr()))

    draws <- rjags::coda.samples(model, c("x", "density"), n.iter = 20L,
                                progress.bar = "none")
    stopifnot(length(draws) == 2L)
    for (chain in draws) {
        values <- as.matrix(chain)
        stopifnot(nrow(values) == 20L, all(is.finite(values)),
                  isTRUE(all.equal(values[, "density"], stats::dnorm(values[, "x"]),
                                   tolerance = 1e-12, check.attributes = FALSE)))
    }
    invisible(rjags::jags.version())
}
