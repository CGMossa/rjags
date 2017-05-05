## Check that centred and non-centred random effects give equivalent results
## for scaled gamma model

library(rjags)
load.module("glm")

set.factory("glm::Holmes-Held", FALSE, type="sampler")
##glm::REGamma sampler will be used for model SGhalft if we don't silence it
set.factory("glm::REGamma", FALSE, type="sampler")

N <- 100
NREP <- 2
sigma.eps <- 0.1
sigma.eps <- 3
sigma.tau <- 2

##set.seed(124213)
mu.y <- matrix(rnorm(N, mean=0, sd=sigma.eps), nrow=N, ncol=NREP, byrow=FALSE)
Y <- matrix(rnorm(N*NREP, mean=mu.y, sd=sigma.tau), nrow=N, ncol=NREP)
Z <- rnorm(N)
DELTA <- rnorm(N)
MU.EPS <- rnorm(1, mean=0, sd=5)


SCALE <- 10
DF <- 2
THIN <- 10
NITER <- 10000

data <- list(N=N, Y=Y, Z=Z, SCALE=SCALE, DF=DF, NREP=NREP, DELTA=DELTA)

m0 <- jags.model("SGnative2a.bug", data=data)
print(names(list.samplers(m0)))
update(m0, 1000)
s0 <- coda.samples(m0, c("alpha", "sigma.eps", "sigma.y"), n.iter=NITER*THIN,
                   thin=THIN)[[1]]

m1 <- jags.model("SGnative2b.bug", data=data)
print(names(list.samplers(m1)))
update(m1, 1000)
s1 <- coda.samples(m0, c("sigma.eps", "sigma.y"), n.iter=NITER*THIN,
                   thin=THIN)[[1]]

par(mfrow=c(2,1))

plot(density(s0[,"sigma.eps"]), main="sigma.eps")
lines(density(s1[,"sigma.eps"]), col="blue")

plot(density(s0[,"sigma.y"]), main="sigma.y")
lines(density(s1[,"sigma.y"]), col="blue")
