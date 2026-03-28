### Show that three different parameterizations of the scaled gamma model
### give the same results

library(rjags)
load.module("glm")

set.factory("glm::Holmes-Held", FALSE, type="sampler")
##glm::REGamma sampler will be used for model SGhalft if we don't silence it
set.factory("glm::REGamma", FALSE, type="sampler")

### Choice of sample size: large(ish) sample N=100 or small sample N=10
N <- 100
##N <- 10

NREP <- 2


### Choice of true standard deviation for random effects
sigma.eps <- 0.1
##sigma.eps <- 5

sigma.eps <- 3
sigma.tau <- 2

##set.seed(124213)
mu.y <- matrix(rnorm(N, mean=0, sd=sigma.eps), nrow=N, ncol=NREP, byrow=FALSE)
Y <- matrix(rnorm(N*NREP, mean=mu.y, sd=sigma.tau), nrow=N, ncol=NREP)
Z <- rnorm(N)

## Choice of prior: weakly informative (SCALE=10) or strongly informative (0.1)
SCALE <- 10
##SCALE <- 0.1

DF <- 2
THIN <- 100
NITER <- 10000

data <- list(N=N, Y=Y, Z=Z, SCALE=SCALE, DF=DF, NREP=NREP)

m0 <- jags.model("SGnative.bug", data=data)
print(names(list.samplers(m0)))
update(m0, 1000)
s0 <- coda.samples(m0, c("sigma.eps", "sigma.y"), n.iter=NITER*THIN,
                   thin=THIN)[[1]]

m1 <- jags.model("SGredundant.bug", data=data)
print(names(list.samplers(m1)))
update(m1, 1000)
s1 <- coda.samples(m1, c("sigma.eps", "sigma.y"), n.iter=NITER*THIN,
                  thin=THIN)[[1]]

m2 <- jags.model("SGhalft.bug", data=data)
print(names(list.samplers(m1)))
update(m2, 1000)
s2 <- coda.samples(m1, c("sigma.eps", "sigma.y"), n.iter=NITER*THIN,
                   thin=THIN)[[1]]

par(mfrow=c(2,1))

plot(density(s0[,"sigma.eps"]), main="sigma.eps")
lines(density(s1[,"sigma.eps"]), col="blue")
lines(density(s2[,"sigma.eps"]), col="red")

plot(density(s0[,"sigma.y"]), main="sigma.y")
lines(density(s1[,"sigma.y"]), col="blue")
lines(density(s2[,"sigma.y"]), col="red")
