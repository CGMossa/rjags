library(survival)
clogit.out <- clogit(case ~ spontaneous + induced + strata(stratum),
                     data=infert)

ord <- order(infert$stratum)
infe <- infert[ord,]

N <- nrow(infert)
strindex <- c((1:N)[!duplicated(infe$stratum)], N+1)

modtext <- "model {

   beta.spon ~ dnorm(0, 1.0E-3)
   beta.induced ~ dnorm(0, 1.0E-3)

   for (i in 1:N) {
      log(prob[i]) <- beta.spon * spontaneous[i] + beta.induced * induced[i]
   }

   for (i in 1:(length(str)-1)) {
      y[str[i]:(str[i+1]-1)] ~ dsample(prob[str[i]:(str[i+1]-1)], 1)
   }
}"

m <- jags.model(textConnection(modtext),
                data=list(spontaneous = infe$spontaneous,
                induced = infe$induced,
                str = strindex,
                y = infe$case,
                N = N))
s <- coda.samples(m, c("beta.spon", "beta.induced"), n.iter=50000,
                  thin=5)


