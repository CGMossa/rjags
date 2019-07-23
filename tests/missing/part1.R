### Check imputation of multivariate normal random variables

library(MASS)
library(rjags)

Nrep <- 10       #Number of replicates for each missing value pattern
m <- 5           #Length of multivariate normal random variables
N <- Nrep * 2^m  #Number of random variables to generate

Nburn <- 1000    #MCMC burnin length
Niter <- 100000  #MCMC number of samples

### Simulate data with missing values

mu <- rnorm(m) # Prior mean
lambda <- rgamma(m, shape=1,rate=1)
Sigma <- rWishart(1, m+1, diag(lambda))[,,1] # Prior variance-covariance matrix
Tau <- solve(Sigma) # Prior precision precision matrix

## Mask shows which values are set to missing
mask <- expand.grid(rep(list(c(FALSE, TRUE)), m))
mask <- matrix(t(mask), nrow=N, ncol=m, byrow=TRUE)

## Generate multivariate normal observations
Y <- mvrnorm(n=N, mu=mu, Sigma=Sigma)
Y[mask] <- NA #Set masked values to missing

### Fit model in JAGS
model.text <- "
model {
for (i in 1:N) {
   Y[i,1:m] ~ dmnorm(mu, Tau)
}
}"
model <- jags.model(textConnection(model.text),
                    data=list(N=N, m=m, mu=mu, Tau=Tau, Y=Y))
update(model, Nburn)
s <- jags.samples(model, "Y", n.iter=Niter)

## Extract posterior mean and variance for missing values
sample.mean <- apply(s$Y, c(1,2), mean)[mask]
sample.var <- apply(s$Y, c(1,2), var)[mask]

## Theoretical values of posterior mean and variance
post.mean <- post.var <- matrix(nrow=N, ncol=m)
for (i in 1:N) {
    g <- mask[i, ]
    if (all(g)) {
        post.mean[i,] <- mu
        post.var[i,] <- diag(Sigma)
    }
    else if (any(g)) {
        post.mean[i,g] <- mu[g] +
            Sigma[g, !g, drop=FALSE] %*% solve(Sigma[!g, !g, drop=FALSE], Y[i,!g] - mu[!g])
        post.var[i,g] <- diag(solve(Tau[g,g,drop=FALSE]))
    }
}
post.mean <- post.mean[mask]
post.var <- post.var[mask]

## Compare sample means and theoretical means
par(mfrow=c(1,2))
plot(post.mean, sample.mean)
abline(0,1)
plot(sqrt(post.var), sqrt(sample.var))
abline(0,1)
