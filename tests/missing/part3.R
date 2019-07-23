## Simulation study using trivariate normal data Y[i, 1:3], where element Y[i, 3] is missing
## Check that we get the same inference on the mean if we:
## a) have a bivariate model in which we observe only Y[i,1:2], or
## b) have a trivariate model in which we include the missing values Y[i,3] as parameters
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
Y[,3] <- NA #Set column 3 to missing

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
   mu12.tv <- mu[1:2]

   # Bivariate outcome, based on columns 1 and 2
   for (i in 1:N) {
      Y12[i,] ~ dmnorm(mu12.bv, Tau12)
   }
   for (i in 1:2) {
      mu12.bv[i] ~ dnorm(0, 1.0E-6)
   }
   Tau12 <- inverse(Sigma[1:2,1:2])
   Sigma <- inverse(Tau)
}"
model <- jags.model(textConnection(model.text), data=list(N=N, Tau=Tau, Y=Y, Y12=Y[,1:2]))
update(model, Nburn)
s <- coda.samples(model, c("mu12.bv", "mu12.tv"), n.iter=Niter)[[1]]

## Check that statistics for mu1.uv and mu1.mv are the same
summary(s)

## Visual check
par(mfrow=c(1,2))
qqplot(s[,"mu12.bv[1]"], s[,"mu12.tv[1]"])
abline(0,1)
qqplot(s[,"mu12.bv[1]"], s[,"mu12.tv[1]"])
abline(0,1)

## Note reduction in effective sample size for the multivariate model
effectiveSize(s)
