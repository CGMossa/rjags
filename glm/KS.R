### R prototype for code used to sample from the variance parameter
### when the logistic distribution is considered as a scale mixture of
### normals.

### X ~ dlogis(0, 1)
### X | lambda ~ dnorm(0, 1/lambda)
### lambda = (2*psi)^2
### psi ~ KS

### Holmes and Held (2006) propose a rejection sampling algorithm for
### lambda | X using a Generalized Inverse Gaussian proposal G(0.5, 1,
### X^2) and a rejection probability - independent of X - based on two
### alternating series expansions of the density of the
### Kolmogorov-Smirnov (KS) distribution.  (Devroye, 1986).

## Left-hand expansion

al <- function(lambda, n) {
    K <- lambda/pi^2
    Z <- exp( - pi^2 / (2 * lambda) )
    if (n %% 2 == 0) {
        ## Even
        ar <- (n + 1)^2 * Z^((n+1)^2 - 1)
    }
    else {
        ## Odd
        ar <-  K * Z^(n^2 - 1)
    }
    return (ar * ifelse(n %% 2 == 0, 1, -1))
}

chl <- function(lambda) {
    ch0 <- 0.5 * log(2) + 2.5 * log(pi) - 2.5 * log(lambda) - (pi^2)/(2*lambda) + lambda/2
    return(exp(ch0))
}

ksl <- function(lambda, N) {

    y <- rep(1, length(lambda))
    for (i in 1:N) {
        y <- y + al(lambda, i)
    }
    return (chl(lambda) * y)
}

## Right-hand expansion

ar <- function(lambda, n) {
    Z <- exp(-lambda/2)
    ar <- (n + 1)^2  * Z^((n + 1)^2 - 1)
    ar * ifelse(n %% 2 == 0, 1, -1)
}

chr <- function(lambda) {
    return(1)
}

ksr <- function(lambda, N) {

    y <- rep(1, length(lambda))
    for (i in 1:N) {
        y <- y + ar(lambda, i)
    }
    return (chr(lambda) * y)
}

## Ranges in which left and right series are alternating
ll <- seq(from=0, to=pi^2, length=100) 
lr <- seq(from=4/3, to=15, length=100)

## Show acceptance rates for both left and right expansions
## Note the large overlap
plot(ll, ksl(ll, 10), type="l", col="blue", xlim=c(0, 15),
     xlab="lambda", ylab="acceptance probability")
lines(lr, ksr(lr, 10), col="red")

## Show the differences between successive approximations using the
## right-hand interval. 
plot(lr, ksr(lr, 1) - ksr(lr,2), type="l", col="red", 
     xlab="lambda", ylab="residual", ylim=c(-0.05, 0.01))
lines(lr, ksr(lr, 2) - ksr(lr, 3), col="blue")
lines(lr, ksr(lr, 4) - ksr(lr, 3), col="green")
##Note how good the first approximation is for lambda > 3
abline(v=3, col="gray") 

## Show the differences between successive approximations using the
## left-hand expansion. 
plot(ll, ksl(ll, 1) - ksl(ll,2), type="l", col="red",
     xlab="lambda", ylab="residual", ylim=c(-0.05, 0.01))
lines(ll, ksl(ll, 2) - ksl(ll, 3), col="blue")
lines(ll, ksl(ll, 4) - ksl(ll, 3), col="green")
##Note how good the first approximation is for lambda < 3
abline(v=3, col="gray") 


##Find the cut-off point with the minimum absolute error in the first
##term of the expansion (cutoff=3.1039, error=3.6e-5)
expansion.error <- function(x)
{
    ldiff <- abs(ksl(x, 1) - ksl(x, 10))
    rdiff <- abs(ksr(x, 1) - ksr(x, 10))
    min(ldiff, rdiff)
}
optimize(expansion.error, interval=c(3,4), maximum=TRUE)
