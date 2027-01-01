args <- commandArgs(trailingOnly=TRUE)
raw <- do.call(rbind,lapply(args[1:2],function(p) read.csv(p,colClasses=c(checksum="character"))))
groups <- split(raw,list(raw$placement,raw$workers,raw$layout,raw$policy,raw$trial),drop=TRUE)
verify <- function(g) {
  stopifnot(nrow(g)==g$workers[1],identical(sort(g$rank),seq_len(g$workers[1])-1L),
            all(g$cpu_begin>=0),all(g$cpu_end>=0),all(g$place>=0),all(g$ns>0),
            length(unique(g$ns))==1,length(unique(g$checksum))==1,
            sum(g$tasks)==96,sum(g$work)==sum(32768+1024*((0:95)%%17)),
            all(g$stolen<=g$tasks))
  if(g$policy[1]=="static") stopifnot(sum(g$stolen)==0)
  data.frame(g[1,c("placement","workers","layout","policy","trial","ns","checksum")],
             stolen=sum(g$stolen),imbalance=max(g$work)/mean(g$work))
}
runs <- do.call(rbind,lapply(groups,verify))
stopifnot(nrow(runs)==72)
paired <- split(runs,list(runs$placement,runs$layout,runs$workers,runs$trial),drop=TRUE)
stopifnot(all(vapply(paired,function(g) nrow(g)==2 && length(unique(g$checksum))==1,logical(1))))
summary <- do.call(rbind,lapply(split(runs,list(runs$placement,runs$workers,runs$layout,runs$policy),drop=TRUE),function(g) {
  stopifnot(nrow(g)==3)
  data.frame(g[1,c("placement","workers","layout","policy")],runs=nrow(g),
             min_ns=min(g$ns),median_ns=median(g$ns),max_ns=max(g$ns),
             median_stolen=median(g$stolen),median_imbalance=median(g$imbalance))
}))
summary$speedup <- vapply(seq_len(nrow(summary)),function(i) {
  ref <- subset(summary, workers==1 & placement==summary$placement[i] &
                layout==summary$layout[i] & policy==summary$policy[i])
  stopifnot(nrow(ref)==1)
  ref$median_ns/summary$median_ns[i]
},numeric(1))
write.csv(runs,"data/runs.csv",row.names=FALSE)
write.csv(summary,"data/summary.csv",row.names=FALSE)
svg("data/scaling.svg",width=9,height=6)
par(mfrow=c(2,2),mar=c(4,4,3,1))
for (binding in c("close","spread")) for (load in c("balanced","skew")) {
  d <- subset(summary,placement==binding & layout==load)
  plot(c(1,4),c(0,max(1,d$speedup)),type="n",xlab="OpenMP workers",ylab="Median speedup",
       main=paste(binding,load),xaxt="n")
  axis(1,at=c(1,2,4))
  abline(h=1,lty=3)
  for (algorithm in c("static","steal")) {
    a <- d[d$policy==algorithm,]
    lines(a$workers,a$speedup,type="b",pch=if (algorithm=="steal") 19 else 1,
          col=if (algorithm=="steal") "steelblue4" else "black")
  }
  legend("topright",c("Static","Steal"),pch=c(1,19),col=c("black","steelblue4"),bty="n",cex=.8)
}
invisible(dev.off())
cat("72 actual timed CPU runs and all static/stealing digests checked.\n")
print(summary,row.names=FALSE)
