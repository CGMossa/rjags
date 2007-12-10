source("../../R/Rcheck.R")
d <- read.jagsdata("oxford-data.R")
inits <- read.jagsdata("oxford-init.R")
m <- jags.model("oxford.bug", d, list(inits,inits), nchain=2, n.adapt=500)
update(m, 500)
x <- coda.samples(m, c("alpha","beta1","beta2","sigma"), 
                  n.iter=20000, thin=10)
source("bench-test1.R")
check.fun()
