library(rjags)

modtext <- "model {
   y ~ dsample(p, K)
   loglik <- logdensity.sample(y, p, K)
   lik <- exp(loglik)
}"

p <- c(1,2,3,4,3.4,2.4,0.5)
pn <- p/sum(p)
Niter <- 10000
N <- length(p)

for (k in 0:N) {

    ## Test that random samples drawn without replacement give same
    ## marginal frequencies as the R sample function
    
    m <- jags.model(textConnection(modtext), data=list(p=p, K=k))
    s <- jags.samples(m, "y", n.iter=Niter)$y

    stopifnot(all(s %in% c(0,1)))
    stopifnot(apply(s,2,sum) == k)

    prev <- apply(s, 1, mean)

    ## Compare with R sample function
    x <- vector("list", Niter)
    for (i in 1:Niter) {
        x[[i]] <- sample(prob=pn, size=k, replace=FALSE, 1:N)
    }
    Rprev <- numeric(N)
    for (j in 1:N) {
        Rprev[j] <- mean(sapply(x, function(y) {j %in% y}))
    }

    ## Test difference between R and JAGS
    sem <- sqrt(Rprev * (1 - Rprev)/Niter)
    delta <- abs(Rprev - prev)
    stopifnot(all(delta <= 5 * sem))
}

for (k in 1:N) {

    ## Test likelihood calculations
    
    m <- jags.model(textConnection(modtext), data=list(p=p, K=k))
    s <- jags.samples(m, c("y", "lik"), n.iter=Niter)

    y <- s$y
    lik <- s$lik

    pdenom <- sum(combn(pn, k, FUN=prod))
    Rlik <- numeric(Niter)
    for (i in 1:Niter) {
        ind <- y[,i,1]
        pnum <- prod(pn^ind)
        Rlik[i] <- pnum/pdenom
    }
    stopifnot(all.equal(c(lik), Rlik))
}
