source("../../R/Rcheck.R")
d <- read.jagsdata("salm-data.R")
inits <- read.jagsdata("salm-init.R")
m <- jags.model("salm.bug", d, list(inits,inits), nchain=2)
update(m, 1000)
x <- coda.samples(m, c("alpha","beta","gamma","sigma","deviance"), 
                  n.iter=50000, thin=10)
source("bench-test1.R")
check.fun()
