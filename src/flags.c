/*
 *  R package rjags file src/flags.c
 *  Copyright (C) 2006-2026 Martyn Plummer and Matt Denwood
 *
 *  This program is free software; you can redistribute it and/or
 *  modify it under the terms of the GNU General Public License
 *  version 2 as published by the Free Software Foundation.
 *
 *  This program is distributed in the hope that it will be useful,
 *  but WITHOUT ANY WARRANTY; without even the implied warranty of
 *  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *  GNU General Public License for more details.
 *
 *  A copy of the GNU General Public License is available at
 *  http://www.r-project.org/Licenses/
 */

#include <R.h>
#include <Rdefines.h>

#include "rjags-build.h"

SEXP get_rjags_cppflags() {
  return Rf_mkString(RJAGS_CPPFLAGS);
}

SEXP get_rjags_cxxflags() {  
  return Rf_mkString(RJAGS_CXXFLAGS);
}

SEXP get_rjags_libs() {  
  return Rf_mkString(RJAGS_LIBS);
}

SEXP get_jags_root() {  
  return Rf_mkString(RJAGS_ROOT);
}
