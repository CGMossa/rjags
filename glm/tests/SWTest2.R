library(mvtnorm)
library(rjags)
load.module("glm")

N <-100
m <- 3
nrep <- 2

sigma.y <- 2
sigma2.eps <- c(2,5,1)

eps <- rmvnorm(N, sigma = diag(sigma2.eps, m, m))
Z <- matrix(rnorm(N*m), nrow=N, ncol=m)
mu.y <- apply(Z * eps, 1, sum)
y <- array(NA, dim=c(N, nrep))
for (r in 1:nrep) {
    y[,r] <- rnorm(N, mu.y, sigma.y)
}

S <- 10

set.factory("glm::REScaledWishart", "sampler", TRUE)
mod <- jags.model("SWnative2.bug",
                  data=list(N=N, y=y, Z=Z, S=S, m=m, nrep=nrep))
names(list.samplers(mod))
if (!("glm::REScaledWishart" %in% names(list.samplers(mod)))) {
    stop ("invalid samplers")
}
update(mod, 10000)
s <- coda.samples(mod, c("sigma.eps"), n.iter=100000, thin=100)

set.factory("glm::REScaledWishart", "sampler", FALSE)
mod2 <- jags.model("SWnative2.bug",
                   data=list(N=N, y=y, Z=Z, S=S, m=m,nrep=nrep))
names(list.samplers(mod2))
if ("glm::REScaledWishart" %in% names(list.samplers(mod2))) {
    stop ("invalid samplers")
}
if (!("glm::ScaledWishart" %in% names(list.samplers(mod2)))) {
    stop ("invalid samplers")
}
update(mod2, 10000)
s2 <- coda.samples(mod2, c("sigma.eps"), n.iter=100000, thin=100)

mod3 <- jags.model("SWmixture2.bug",
                   data=list(N=N, y=y, Z=Z, S=S, m=m, nrep=nrep))
names(list.samplers(mod3))
update(mod3, 10000)
s3 <- coda.samples(mod3, c("sigma.eps"), n.iter=100000, thin=100)

par(mfrow=c(m,m))
for (i in 1:(m*m)) {
    plot(density(s[[1]][,i]), main=varnames(s)[i])
    lines(density(s2[[1]][,i]), col="red")
    lines(density(s3[[1]][,i]), col="blue")
}

