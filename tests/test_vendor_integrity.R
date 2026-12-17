## tests/test_vendor_integrity.R — Rule 13: every R/vendor/ file body is byte-identical to
## its source at Fsoil tag analysis-freeze-2026-12-16.
##
## Two independent checks per file:
##   (1) against `git show <tag>:<path>` in Fsoil_aridlands (read-only; CLAUDE.md R1), over
##       the recorded line range;
##   (2) whole-file bodies only: `git hash-object --stdin` of the body (computed here, no
##       write) equals the blob recorded in the header.
## Run from the project root:  Rscript tests/test_vendor_integrity.R   (stops on failure)

FSOIL <- path.expand("~/Research/R/Fsoil_aridlands")
SENTINEL <- "## ---- END VENDOR HEADER: everything below this line is verbatim from the source ----"

files <- list.files("R/vendor", pattern = "\\.R$", full.names = TRUE)
stopifnot(length(files) >= 6)
fails <- 0L
for (f in files) {
  raw <- readBin(f, "raw", file.size(f))
  txt <- rawToChar(raw)
  pos <- regexpr(SENTINEL, txt, fixed = TRUE)
  if (pos < 0) { message("FAIL ", f, ": no sentinel"); fails <- fails + 1L; next }
  body_start <- pos + nchar(SENTINEL, type = "bytes") + 1L          # skip the sentinel's newline
  body <- raw[body_start:length(raw)]
  hdr <- strsplit(substr(txt, 1, pos - 1), "\n")[[1]]
  field <- function(k) sub(paste0("^## ", k, ":\\s*"), "", grep(paste0("^## ", k, ":"), hdr, value = TRUE))
  tag <- field("Tag"); src <- field("Source path"); blob <- field("Source git blob"); lines <- field("Lines")
  tmp <- tempfile()
  st <- system2("git", c("-C", shQuote(FSOIL), "show", shQuote(paste0(tag, ":", src))), stdout = tmp)
  ref <- readBin(tmp, "raw", file.size(tmp))
  if (lines != "whole file") {
    r <- as.integer(strsplit(sub(" .*", "", lines), "-")[[1]])
    nl <- which(ref == as.raw(10L))
    ref <- ref[(if (r[1] == 1) 1L else nl[r[1] - 1] + 1L):nl[r[2]]]
  }
  ok1 <- st == 0 && identical(body, ref)
  ok2 <- TRUE
  if (lines == "whole file") {
    bf <- tempfile(); writeBin(body, bf)
    h <- system2("git", c("hash-object", "--stdin"), stdin = bf, stdout = TRUE)
    ok2 <- identical(h, blob)
  }
  message(if (ok1 && ok2) "PASS " else "FAIL ", basename(f), "  <- ", tag, ":", src, " (", lines, ")",
          if (lines == "whole file") paste0("; blob ", if (ok2) "matches" else "DIFFERS") else "")
  if (!(ok1 && ok2)) fails <- fails + 1L
}
if (fails > 0) stop("Vendor integrity: ", fails, " file(s) differ from the tag.")
message("Vendor integrity: all ", length(files), " vendored files are byte-identical to the tag.")
