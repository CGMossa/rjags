library(rjags)
load.module("glm")

set.factory("glm::REGamma", FALSE, type="sampler")

N <- 100
NREP <- 2
Z <- rep(1, N)

## Unscaled mean an residuals
mean0 <- matrix(rnorm(N), nrow=N, ncol=NREP, byrow=FALSE)
resid0 <- matrix(rnorm(N*NREP), nrow=N, ncol=NREP)

sim.sgamma <- function(sigma.y, sigma.eps, modfile, scale=2, df=2)
{
    mu.y <- mean0 * sigma.eps
    Y <- mu.y + sigma.y * resid0

    data <- list(N=N, NREP=NREP, SCALE=scale, DF=df, Y=Y, Z=Z)
    m <- jags.model(modfile, data=data)
    update(m, 1000)
    coda.samples(m, c("tau.eps", "sigma.eps", "tau.y"), n.iter=1000)
}

s <- vector("list", 3)
s[[1]] <- sim.sgamma(1, 0.1, "SGnative.bug")
s[[2]] <- sim.sgamma(1, 1, "SGnative.bug")
s[[3]] <- sim.sgamma(0.1, 1, "SGnative.bug")

par(mfrow=c(3,1), "mar"=c(4.1, 4.1, 2.1, 2.1))
traceplot(s[[1]][,"sigma.eps"], main="sigma.y=1, sigma.eps=0.1")
traceplot(s[[2]][,"sigma.eps"], main="sigma.y=1, sigma.eps=1")
traceplot(s[[3]][,"sigma.eps"], main="sigma.y=0.1, sigma.eps=1")

