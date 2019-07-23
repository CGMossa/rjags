## Simulation study using trivariate normal data Y[i, 1:3], where elements Y[i, 1:2] are missing
## Check that we get the same inference on the mean if we:
## a) have a univariate model in which we observe only Y[i,1], or
## b) have a multivariate model in which we include the missing values Y[i,1:2] as parameters
##    to be estimated in our model

library(MASS)
library(rjags)

Nburn <- 1000   #MCMC burnin length
Niter <- 10000  #MCMC number of samples
N <- 100        #Number of observations to simulate

### Simulate data with missing values

mu <- rnorm(3) # Prior mean
lambda <- rgamma(3, shape=1, rate=1)
Sigma <- rWishart(1, 4, diag(lambda))[,,1] # Prior variance-covariance matrix
Tau <- solve(Sigma) # Prior precision precision matrix

## Generate trivariate normal observations
Y <- mvrnorm(n=N, mu=mu, Sigma=Sigma)
Y1 <- Y[,1]
Y[,2:3] <- NA #Set columns 2,3 to missing

### Fit model in JAGS
model.text <- "
model {
   # Multivariate outcome, with columns 2 and 3 missing
   for (i in 1:N) {
      Y[i,1:3] ~ dmnorm(mu, Tau)
   }
   for (i in 1:3) {
      mu[i] ~ dnorm(0, 1.0E-6)
   }
   mu1.mv <- mu[1]

   # Univariate outcome, based on column 1
   for (i in 1:N) {
      Y1[i] ~ dnorm(mu1.uv, Tau1)
   }
   mu1.uv ~ dnorm(0, 1.0E-6)
   Tau1 <- 1/Sigma[1,1]
   Sigma <- inverse(Tau)
}"
model <- jags.model(textConnection(model.text), data=list(N=N, Tau=Tau, Y=Y, Y1=Y1))
update(model, Nburn)
s <- coda.samples(model, c("mu1.mv", "mu1.uv"), n.iter=Niter)

## Check that statistics for mu1.uv and mu1.mv are the same
summary(s)

## Visual check
qqplot(s[[1]][,1], s[[1]][,2])
abline(0,1)

## Note reduction in effective sample size for the multivariate model
effectiveSize(s)
