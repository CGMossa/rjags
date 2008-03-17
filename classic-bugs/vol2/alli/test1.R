source("../../R/Rcheck.R")
d <- read.jagsdata("alli-data.R")
inits <- read.jagsdata("alli-inits.R")
m <- jags.model("alli.bug", d, inits, nchain=2)
update(m, 1000)
x <- coda.samples(m, "b", thin=10, n.iter=10000)
x <- x[,c(1,5,9,13,17)]
source("bench-test1.R")
check.fun()
