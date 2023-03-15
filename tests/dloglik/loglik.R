## Simulate simple normal location-scale model
set.seed(1503)
N <- 20
data <- list(x = rnorm(N, mean=1, sd=2))
inits <- list(sigma = 1, mu = 0)

library(rjags)

## Full-probability model

m0 <- jags.model("dnorm.bug", data=data, inits=inits, n.chains=1)
update(m0, 1000)
s0 <- coda.samples(m0, c("mu", "sigma"), n.iter=5000, thin=5)
summary(s0)
plot(s0)

## Pseudo-likelihood model

m1 <- jags.model("dloglik.bug", data=data, inits=inits, n.chains=1)
update(m1, 1000)
s1 <- coda.samples(m1, c("mu", "sigma"), n.iter=10000, thin=10)
summary(s1)
plot(s1)

## Diagnostics 
## Compare output of bothmodels with QQ plots

qqplot(s0[[1]][,"mu"], s1[[1]][,"mu"])
abline(0,1)

qqplot(s0[[1]][,"sigma"], s1[[1]][,"sigma"])
abline(0,1)

## Compare samplers
list.samplers(m0) # Recognizes conjugacy
list.samplers(m1) # Does not recognize conjugacy
              
