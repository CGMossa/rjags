source("../../R/Rcheck.R")
d <- read.jagsdata("salm-data.R")
inits <- read.jagsdata("salm-init.R")
m <- jags.model("salm-pareto.bug", d, inits, n.chains=2, n.adapt=10000)
update(m, 1000)
x <- coda.samples(m, c("alpha","beta","gamma","sigma","deviance"), 
                  n.iter=50000, thin=10)
source("bench-test2.R")
check.fun()
