## Example 1 from Spencer (2021)
## Bivariate normal with initial value far from the mode of the target
## distribution.

library(rjags)

## For JAGS 5.0.0-beta2 and above, EllipticalSlice takes priority
set.factory("bugs::EllipticalSlice", FALSE, type="sampler")

jags.seed(0204)
m <- jags.model("example1.bug",
                data=list(Y=1),
                inits=list("X"=c(0,0)),
                n.chain=1,
                n.adapt=5000)
list.samplers(m)

update(m, 5000)
s <- coda.samples(m, "X", n.iter=10000)[[1]]

## Check that the posterior mean and variance is correct
apply(s, 2, mean)
var(s)

## Overall acceptance rate of the delayed rejection algorithm
1 -  rejectionRate(s)
