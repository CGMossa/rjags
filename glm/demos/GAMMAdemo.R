library(rjags)
load.module("glm")

set.factory("glm::REGamma", FALSE, type="sampler")

N <- 100
NREP <- 2
SHAPE <- 0.5
RATE <- 0.01

## Unscaled mean an residuals
mean0 <- matrix(rnorm(N), nrow=N, ncol=NREP, byrow=FALSE)
resid0 <- matrix(rnorm(N*NREP), nrow=N, ncol=NREP)

sim.gamma <- function(sigma.y, sigma.eps, modfile, shape=1e-3, rate=1e-3)
{
    mu.y <- mean0 * sigma.eps
    Y <- mu.y + sigma.y * resid0

    data <- list(N=N, NREP=NREP, SHAPE=SHAPE, RATE=RATE, Y=Y)
    m <- jags.model(modfile, data=data)
    update(m, 10000)
    coda.samples(m, c("tau.eps", "sigma.eps", "tau.y"), n.iter=100000, thin=100)
}

s <- vector("list", 3)
s[[1]] <- sim.gamma(1, 0.1, "GAMMAsufficiency.bug")
s[[2]] <- sim.gamma(1, 1, "GAMMAsufficiency.bug")
s[[3]] <- sim.gamma(0.1, 1, "GAMMAsufficiency.bug")

par(mfrow=c(3,1), "mar"=c(4.1, 4.1, 2.1, 2.1))
traceplot(s[[1]][,"sigma.eps"], main="sigma.y=1, sigma.eps=0.1")
traceplot(s[[2]][,"sigma.eps"], main="sigma.y=1, sigma.eps=1")
traceplot(s[[3]][,"sigma.eps"], main="sigma.y=0.1, sigma.eps=1")

s2 <- vector("list", 3)
s2[[1]] <- sim.gamma(1, 0.1, "GAMMAancillary.bug")
s2[[2]] <- sim.gamma(1, 1, "GAMMAancillary.bug")
s2[[3]] <- sim.gamma(0.1, 1, "GAMMAancillary.bug")

x11()
par(mfrow=c(3,1),"mar"=c(4.1, 4.1, 2.1, 2.1))
traceplot(s2[[1]][,"sigma.eps"], main="sigma.y=1, sigma.eps=0.1")
traceplot(s2[[2]][,"sigma.eps"], main="sigma.y=1, sigma.eps=1")
traceplot(s2[[3]][,"sigma.eps"], main="sigma.y=0.1, sigma.eps=1")

set.factory("glm::REGamma", TRUE, type="sampler")

s3 <- vector("list", 3)
s3[[1]] <- sim.gamma(1, 0.1, "GAMMAsufficiency.bug")
s3[[2]] <- sim.gamma(1, 1, "GAMMAsufficiency.bug")
s3[[3]] <- sim.gamma(0.1, 1, "GAMMAsufficiency.bug")

par(mfrow=c(3,1), "mar"=c(4.1, 4.1, 2.1, 2.1))
traceplot(s3[[1]][,"sigma.eps"], main="sigma.y=1, sigma.eps=0.1")
traceplot(s3[[2]][,"sigma.eps"], main="sigma.y=1, sigma.eps=1")
traceplot(s3[[3]][,"sigma.eps"], main="sigma.y=0.1, sigma.eps=1")
