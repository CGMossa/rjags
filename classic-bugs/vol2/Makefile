JAGS ?= /usr/local/bin/jags
TIME = /usr/bin/time
EXAMPLES ?= asia biops eyes stagnant pigs \
         alli beetles birats dugongs hearts jaw orange schools 

all:

bench:
	@echo "Creating new benchmark results"
	@for d in $(EXAMPLES); do \
	    (echo $${d}; \
	    cd $${d}; \
	    for cmdfile in `ls test*.cmd`; do \
	       echo "Running " $${cmdfile}; \
	       ($(JAGS) $${cmdfile} && \
	       Rscript -e "benchfile='bench-$${cmdfile%%.cmd}.R'; source('../../R/bench.R')";) || exit 1; \
	    done;) || exit 1;\
	done;

check: clean
	@echo "Checking output against benchmark results"
	@for d in $(EXAMPLES); do \
	   (cd $${d} && \
	    for cmdfile in `ls test*.cmd`; do \
	      ($(JAGS) $${cmdfile} && \
	       Rscript -e "source('bench-$${cmdfile%%.cmd}.R'); source('../../R/check.R')";) \
		|| exit 1; \
	    done;) || exit 1;\
	done;

Rcheck: 
	@echo "Checking output against benchmark results"
	@for d in $(EXAMPLES); do \
	   (cd $${d} && \
	   for cmdfile in `ls test*.R`; do \
	      R --vanilla  < $${cmdfile} || exit 1; \
	   done;) || exit 1;\
	done;

checktime:
	rm -f times
	@for d in $(EXAMPLES); do \
	   (cd $${d} && \
	    for cmdfile in `ls test*.cmd`; do \
	      ($(TIME)  -f "$${d} $${cmdfile} %e %U %S" -o ../times -a \
	      $(JAGS) $${cmdfile};) || exit 1; \
	    done;) || exit 1;\
	done;

clean:
	@for d in $(EXAMPLES); do \
	   (cd $${d} && rm -f core jags.out jags.ind jags.dump \
            CODAchain*.txt CODAindex.txt gmon.out) || exit 1; \
	done;

distclean: clean
	@for d in $(EXAMPLES); do \
	   (cd $${d} && rm -f bench-*.R) || exit 1; \
	done;
