source("../../R/Rcheck.R")
d <- read.jagsdata("line-data.R")
initfun <- function() {
    list(alpha=rnorm(1), beta=rnorm(1), tau=rgamma(1, shape=1, rate=1))
}
m <- jags.model("line.bug", data=d, inits=initfun) 
check.data(m, d)
update(m, 1000)
x <- coda.samples(m, c("alpha","beta","sigma","tau"), n.iter=10000)
source("bench-test1.R")
check.fun()
