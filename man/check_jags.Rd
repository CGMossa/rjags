\name{check_jags}
\alias{check_jags}
\title{Check Downstream JAGS Module Loading and Sampling}
\description{
Loads the installed package's JAGS module from disk, reactivates it by
name, and evaluates its JRmath function in two chains. Checks that thread
assignment preserves the model and that each density agrees with R.
}
\usage{check_jags()}
\value{The runtime JAGS version, invisibly. A failed check raises an error.}
