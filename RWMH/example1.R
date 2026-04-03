## Example 1 from Spencer (2021)
## Bivariate normal with initial value far from the mode of the target
## distribution.

library(rjags)

jags.seed(0204)
m <- jags.model("example1.bug",
                data=list(Y=1),
                inits=list("X"=c(0,0)),
                n.chain=1,
                n.adapt=10000)
list.samplers(m)

s <- coda.samples(m, "X", n.iter=10000)

## Check that the posterior mean and variance is correct
apply(s[[1]], 2, mean)
var(s[[1]])

## Overall acceptance rate of the delayed rejection algorithm
1 -  rejectionRate(s)
