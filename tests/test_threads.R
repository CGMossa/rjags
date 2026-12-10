library(rjags)

con <- textConnection("model { x ~ dnorm(0, 1) }")
model <- jags.model(con, n.chains = 2L, n.threads = 2L, n.adapt = 0L, quiet = TRUE)
close(con)
ptr <- model$ptr()
threads <- nthread(model)
stopifnot(threads %in% c(1L, 2L))

nthread(model) <- 1L
stopifnot(identical(model$ptr(), ptr), nthread(model) == 1L)
nthread(model) <- 2L
stopifnot(identical(model$ptr(), ptr), nthread(model) == threads)

draws <- coda.samples(model, "x", n.iter = 10L, progress.bar = "none")
stopifnot(length(draws) == 2L, coda::niter(draws) == 10L,
          all(is.finite(as.matrix(draws))))
