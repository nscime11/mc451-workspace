# MC451 — reads Nick's final coded data and the verified critic-score lookup.
# Run from the course repository root. Quarto uses this same working directory.
d <- read.csv("data/comic_chart_data.csv", check.names = FALSE, na.strings = c("", "NA"))
scores <- read.csv("data/film_scores.csv", check.names = FALSE)
source_log <- read.csv("data/comic_source_log.csv", check.names = FALSE)
names(d) <- c("character","movie","release_date","chart_month","relative","title","issue","rank","top10","top100","metric","url","notes")
names(scores) <- c("movie","score","score_url")
d$top10 <- trimws(d$top10) == "Yes"
d$top100 <- trimws(d$top100) == "Yes"
d$phase <- ifelse(d$relative < 0, "Before", ifelse(d$relative == 0,"Release","After"))
d$rank <- as.numeric(d$rank)
d$score <- scores$score[match(d$movie,scores$movie)]
stopifnot(nrow(d) == length(unique(paste(d$movie,d$chart_month))), all(!is.na(d$score)), all(d$top10 == (!is.na(d$rank) & d$rank <= 10)), all(d$top100 == (!is.na(d$rank) & d$rank <= 100)), all(table(d$movie)==13))
# Verify relative dates, source-log links, and the eligibility rule.
rel_check <- (as.integer(substr(d$chart_month,1,4))-as.integer(substr(d$release_date,1,4)))*12 + as.integer(substr(d$chart_month,6,7))-as.integer(substr(d$release_date,6,7))
stopifnot(all(rel_check == d$relative), setequal(d$url, source_log[["Source URL"]]))
valid <- !is.na(d$rank)
stopifnot(all(mapply(function(ch,ti) grepl(ch,ti,ignore.case=TRUE,fixed=FALSE),d$character[valid],d$title[valid])))
movies <- scores$movie
film <- do.call(rbind,lapply(movies,function(m) {
  x <- d[d$movie == m, ]
  data.frame(movie=m,character=x$character[1],score=x$score[1],n=nrow(x),top10=sum(x$top10),top100=sum(x$top100),rank_n=sum(!is.na(x$rank)),mean_rank=mean(x$rank,na.rm=TRUE))
}))
film$p10 <- film$top10/film$n*100
film$p100 <- film$top100/film$n*100
movie_short <- c("Dark Knight","Dark Knight Rises","Superman Returns","Man of Steel","First Avenger","Winter Soldier","Iron Man","Iron Man 2")
film$short <- movie_short
phase <- do.call(rbind,lapply(c("Before","Release","After"),function(p) {
  x <- d[d$phase==p, ]
  data.frame(phase=p,n=nrow(x),top10=sum(x$top10),top100=sum(x$top100),rank_n=sum(!is.na(x$rank)),mean_rank=mean(x$rank,na.rm=T))
}))
char <- do.call(rbind,lapply(unique(d$character),function(c) {
  x <- d[d$character==c, ]
  data.frame(character=c, n=nrow(x),top10=sum(x$top10),top100=sum(x$top100),mean_rank=mean(x$rank,na.rm=T))
}))
test10 <- cor.test(film$score,film$p10,method="pearson")
test100 <- cor.test(film$score,film$p100,method="pearson")
test_rank <- cor.test(film$score,film$mean_rank,method="pearson")
pct <- function(n,k) sprintf("%.1f",100*n/k)
fmt <- function(x) sprintf("%.2f",x)
n <- nrow(d)
ranked <- sum(!is.na(d$rank))
m <- list(
  n=n, charts=length(unique(d$chart_month)), movies=nrow(film), chars=length(unique(d$character)),
  start=format(as.Date(min(d$chart_month)), "%B %Y"), end=format(as.Date(max(d$chart_month)), "%B %Y"),
  ranked=ranked, none=sum(is.na(d$rank)), t10=sum(d$top10), t100=sum(d$top100),
  t10_pct=pct(sum(d$top10),n),t100_pct=pct(sum(d$top100),n), t10_no=sum(!d$top10),t100_no=sum(!d$top100),
  ranks_mean=fmt(mean(d$rank,na.rm=T)),ranks_sd=fmt(sd(d$rank,na.rm=T)),ranks_median=fmt(median(d$rank,na.rm=T)),
  ranks_min=min(d$rank,na.rm=T),ranks_max=max(d$rank,na.rm=T),
  title_n=length(unique(tolower(d$title[!is.na(d$rank)]))),
  score_min=min(film$score),score_max=max(film$score),score_mean=fmt(mean(film$score)),score_sd=fmt(sd(film$score)),score_med=fmt(median(film$score)),
  r10=fmt(unname(test10$estimate)), p10=sprintf("%.3f",test10$p.value),
  r100=fmt(unname(test100$estimate)), p100=sprintf("%.3f",test100$p.value),
  rrank=fmt(unname(test_rank$estimate)),prank=sprintf("%.3f",test_rank$p.value),
  df=unname(test10$parameter),tstat=fmt(unname(test10$statistic)), rlow=fmt(test10$conf.int[1]),rhigh=fmt(test10$conf.int[2]),
  pre_n=phase$n[1],rel_n=phase$n[2],post_n=phase$n[3],
  pre10=phase$top10[1],rel10=phase$top10[2],post10=phase$top10[3],
  pre_pct=pct(phase$top10[1],phase$n[1]),rel_pct=pct(phase$top10[2],phase$n[2]),post_pct=pct(phase$top10[3],phase$n[3]),
  pre100=phase$top100[1],rel100=phase$top100[2],post100=phase$top100[3],
  pre_rank=fmt(phase$mean_rank[1]),rel_rank=fmt(phase$mean_rank[2]),post_rank=fmt(phase$mean_rank[3]),
  bat10=char$top10[char$character=="Batman"],sup10=char$top10[char$character=="Superman"],
  cap10=char$top10[char$character=="Captain America"],iron10=char$top10[char$character=="Iron Man"],
  char_n=char$n[1], available=sum(source_log[["Usable for study? (Yes/No)"]]=="Yes"),
  note_n=sum(!is.na(d$notes)), per_movie=film$n[1], rel_min=min(d$relative),rel_max=max(d$relative),
  nr_min=min(film$rank_n), rank_outside=sum(!is.na(d$rank)&d$rank>100)
)
