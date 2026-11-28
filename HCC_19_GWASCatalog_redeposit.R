#!/usr/bin/env Rscript
## HCC_19_GWASCatalog_redeposit.R
## Rebuild the METAL summary statistics deposited in the GWAS Catalog
## (GCST90860789 all, GCST90860790 EUR, GCST90860791 EAS) from the raw METAL output:
## corrected effect/other allele labels, approximate log OR and SE, per-variant N,
## and log OR / SE from an IVW METAL run of the same cohorts (HCC_19_METAL_IVW_Script.txt).

.libPaths(c(
  "/rds/homes/m/mannjp/mannjp-mann-lab/Rtempdir",
  "/rds/homes/m/mannjp/R/library/4.4.1/EL8-ice",
  "/rds/homes/m/mannjp/R/library/4.4.1/EL8-spr",
  "/rds/homes/m/mannjp/R/x86_64-pc-linux-gnu-library/4.5",
  "/rds/homes/m/mannjp/R/x86_64-pc-linux-gnu-library/4.4",
  .libPaths()
))
suppressPackageStartupMessages(library(data.table))
setDTthreads(32)

fread_gz <- function(f, ...) {
  if (!file.exists(f)) stop("File not found: ", f)
  fread(cmd = paste("gzip -dc", shQuote(f)), ...)
}

base      <- Sys.getenv("HCC_BASE", "/rds/projects/m/mannjp-mann-lab/HCC_GWAS")
metal_dir <- file.path(base, "METAL/METAL_output")
post_dir  <- file.path(base, "HCC_post")
orig_dir  <- file.path(base, "GWAS_Cat_upload")
out_dir   <- Sys.getenv("HCC_OUT", file.path(base, "GWASCatalog_redeposit"))
cohort_f  <- Sys.getenv("HCC_COHORTS", file.path(out_dir, "HCC_19_cohorts.tsv"))
run_these <- strsplit(Sys.getenv("HCC_ANALYSES", "all,EUR,EAS"), ",")[[1]]
require_ivw <- Sys.getenv("HCC_REQUIRE_IVW", "TRUE") == "TRUE"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

## ---- cohorts ----
cohorts <- fread(cohort_f, colClasses = list(numeric = c("metal_weight", "n_cases", "n_controls")))
cohorts[, n_eff := 4 / (1 / n_cases + 1 / n_controls)]
cohorts[, weight_over_neff := metal_weight / n_eff]
setkey(cohorts, study)
fwrite(cohorts, file.path(out_dir, "cohort_weights_and_effective_N.tsv"), sep = "\t")
print(cohorts)

## order = PROCESS order in HCC_06_METAL_Script_13Oct25_v2.txt (Direction string)
analyses <- list(
  all = list(gcst = "GCST90860789", ancestry = "all ancestries (European, East Asian, African, Admixed American, mixed)",
             order = c("AOU", "MVP_EUR", "MVP_AFR", "MVP_AMR", "KoGES", "BBJ", "Finngen", "plco",
                       "bcm", "CKBB", "UKBB", "decode", "intermountain", "Trepo", "TPMI")),
  EUR = list(gcst = "GCST90860790", ancestry = "European",
             order = c("MVP_EUR", "Finngen", "bcm", "UKBB", "decode", "intermountain", "Trepo")),
  EAS = list(gcst = "GCST90860791", ancestry = "East Asian",
             order = c("KoGES", "BBJ", "CKBB", "TPMI"))
)

known <- data.table(rsid = c("rs738409", "rs58542926"),
                    gene = c("PNPLA3 p.Ile148Met", "TM6SF2 p.Glu167Lys"),
                    risk_allele = c("G", "T"))

build <- function(name, a) {
  message("\n==================== ", name, " (", a$gcst, ") ====================")
  co <- cohorts[a$order]
  if (anyNA(co$n_cases) || anyNA(co$n_controls))
    stop("Fill n_cases / n_controls in HCC_19_cohorts.tsv for: ",
         paste(co[is.na(n_cases) | is.na(n_controls), study], collapse = ", "))

  ## ---- sample-size METAL ----
  ss <- fread(file.path(metal_dir, paste0("METAL_", name, "_v21.tbl")),
              colClasses = list(character = "P-value"))
  setnames(ss,
           c("MarkerName", "Allele1", "Allele2", "Freq1", "MinFreq", "MaxFreq",
             "Weight", "Zscore", "P-value", "Direction"),
           c("rsid", "ea", "oa", "eaf", "min_eaf", "max_eaf",
             "metal_weight", "z", "p", "direction"))
  ss[, FreqSE := NULL]
  stopifnot(all(nchar(ss$direction) == length(a$order)))
  n_raw <- nrow(ss)

  ## per-variant counts from the Direction string
  ss[, `:=`(n_studies = 0L, n_eff = 0, n_cases = 0, n_controls = 0, w_check = 0)]
  for (k in seq_along(a$order)) {
    pres <- substr(ss$direction, k, k) != "?"
    ss[pres, `:=`(n_studies  = n_studies + 1L,
                  n_eff      = n_eff + co$n_eff[k],
                  n_cases    = n_cases + co$n_cases[k],
                  n_controls = n_controls + co$n_controls[k],
                  w_check    = w_check + co$metal_weight[k])]
  }
  ss <- ss[n_studies >= 2]
  n_ge2 <- nrow(ss)
  bad_w <- ss[abs(w_check - metal_weight) > 1, .N]
  if (bad_w > 0) warning(bad_w, " variants: METAL Weight does not equal the sum of weights in Direction")
  ss[, w_check := NULL]
  ss[, `:=`(ea = toupper(ea), oa = toupper(oa))]

  ## ---- GRCh38 coordinates ----
  mu <- fread_gz(file.path(post_dir, paste0("METAL_", name, "_sumstats_v2.txt.gz")),
                 select = c("SNP", "CHR", "BP", "A1", "A2"))
  setnames(mu, "SNP", "rsid")
  m <- merge(ss[, .(rsid, ea, oa)], mu, by = "rsid")
  m[, orient := fifelse(A2 == ea & A1 == oa, "same",
                fifelse(A2 == oa & A1 == ea, "flipped_by_MungeSumstats", "allele_mismatch"))]
  message("Orientation of munged file relative to raw METAL:")
  print(m[, .N, by = orient])
  m <- unique(m[orient != "allele_mismatch"], by = "rsid")
  ss <- merge(ss, m[, .(rsid, chromosome = CHR, base_pair_location = BP)], by = "rsid")
  n_coord <- nrow(ss)
  message("Variants without GRCh38 coordinates (dropped): ", n_ge2 - n_coord)

  ## ---- approximate log OR: SE = 2 / sqrt(2 f (1-f) Neff), beta = Z * SE ----
  ss[, se_z := fifelse(eaf > 0 & eaf < 1, 2 / sqrt(2 * eaf * (1 - eaf) * n_eff), NA_real_)]
  ss[, beta_z := z * se_z]
  n_eaf01 <- ss[is.na(se_z), .N]
  message("Variants with pooled EAF of 0 or 1 (no beta/SE; dropped): ", n_eaf01)
  ss <- ss[!is.na(se_z)]

  ## ---- IVW METAL ----
  ivw_f <- file.path(metal_dir, paste0("METAL_", name, "_IVW_1.tbl"))
  if (file.exists(ivw_f)) {
    iv <- fread(ivw_f,
                select = c("MarkerName", "Allele1", "Allele2", "Effect", "StdErr", "P-value", "HetISq", "HetPVal"),
                colClasses = list(character = "P-value"))
    setnames(iv, c("rsid", "iea", "ioa", "ivw_beta", "ivw_se", "ivw_p", "ivw_het_isq", "ivw_het_p"))
    iv[, `:=`(iea = toupper(iea), ioa = toupper(ioa))]
    ss <- merge(ss, iv, by = "rsid", all.x = TRUE)
    ss[!is.na(iea) & iea == oa & ioa == ea, ivw_beta := -ivw_beta]
    ss[!is.na(iea) & !((iea == ea & ioa == oa) | (iea == oa & ioa == ea)),
       `:=`(ivw_beta = NA_real_, ivw_se = NA_real_, ivw_p = NA_character_,
            ivw_het_isq = NA_real_, ivw_het_p = NA_real_)]
    ss[, c("iea", "ioa") := NULL]
    message("Variants without an IVW estimate: ", ss[is.na(ivw_beta), .N])
    message("Sign agreement, IVW beta vs sample-size Z (|Z| > 2): ",
            round(ss[abs(z) > 2 & !is.na(ivw_beta), mean(sign(ivw_beta) == sign(z))], 4))
  } else if (require_ivw) {
    stop("IVW METAL output not found: ", ivw_f, " (run HCC_19_METAL_IVW_Script.txt first)")
  } else {
    warning("IVW METAL output not found; IVW columns left empty (testing only)")
    ss[, `:=`(ivw_beta = NA_real_, ivw_se = NA_real_, ivw_p = NA_character_,
              ivw_het_isq = NA_real_, ivw_het_p = NA_real_)]
  }

  ## ---- GWAS-SSF v1.0 ----
  ss[, chromosome := sub("^chr", "", as.character(chromosome))]
  ss[chromosome == "X", chromosome := "23"]
  ss[chromosome == "Y", chromosome := "24"]
  ss[chromosome %in% c("MT", "M"), chromosome := "25"]
  ss[, chromosome := as.integer(chromosome)]
  ok_allele <- ss[, grepl("^[ACGT]+$", ea) & grepl("^[ACGT]+$", oa)]
  if (any(!ok_allele)) message("Dropping ", sum(!ok_allele), " variants with non-ACGT alleles")
  ss <- ss[ok_allele & !is.na(chromosome)]
  p_num <- as.numeric(ss$p)
  if (any(p_num <= 0 | p_num > 1, na.rm = TRUE)) warning("p values outside (0, 1]: ", sum(p_num <= 0 | p_num > 1, na.rm = TRUE))
  setorder(ss, chromosome, base_pair_location)

  out <- ss[, .(chromosome, base_pair_location,
                effect_allele = ea, other_allele = oa,
                beta = signif(beta_z, 6), standard_error = signif(se_z, 6),
                effect_allele_frequency = signif(eaf, 6), p_value = p,
                rsid,
                z_score = z,
                n = n_cases + n_controls, n_eff = round(n_eff, 1), n_cases, n_controls,
                n_studies, direction, metal_weight,
                min_eaf = signif(min_eaf, 6), max_eaf = signif(max_eaf, 6),
                ivw_beta = signif(ivw_beta, 6), ivw_standard_error = signif(ivw_se, 6), ivw_p_value = ivw_p,
                ivw_het_isq, ivw_het_p_value = ivw_het_p)]

  message("Known risk alleles (beta, z and ivw_beta should be > 0 when effect_allele is the risk allele):")
  print(merge(known, out[, .(rsid, effect_allele, other_allele, effect_allele_frequency, beta, z_score, ivw_beta, p_value)],
              by = "rsid", all.x = TRUE))

  f <- file.path(out_dir, paste0(a$gcst, ".tsv.gz"))
  fwrite(out, f, sep = "\t", na = "#NA", quote = FALSE, compress = "gzip")
  md5 <- unname(tools::md5sum(f))

  writeLines(c(
    "# Study meta-data",
    paste0("date_metadata_last_modified: ", format(Sys.Date())),
    paste0("gwas_id: ", a$gcst),
    "trait_description:",
    "- hepatocellular carcinoma",
    "# Genotyping Information",
    "genome_assembly: GRCh38",
    "coordinate_system: 1-based",
    "# Summary Statistic information",
    paste0("data_file_name: ", basename(f)),
    "file_type: GWAS-SSF v1.0",
    paste0("data_file_md5sum: ", md5),
    "is_harmonised: false",
    "is_sorted: true",
    "analysis_software: METAL (2011-03-25)",
    "# Sample Information",
    "samples:",
    paste0("- sample_size: ", sum(co$n_cases + co$n_controls)),
    paste0("  sample_ancestry: \"", a$ancestry, "\""),
    "  ancestry_method: as defined by each contributing cohort",
    "case_control_study: true",
    paste0("case_count: ", sum(co$n_cases)),
    paste0("control_count: ", sum(co$n_controls)),
    "sex: combined",
    "# Correction",
    paste0("correction_note: \"Replaces the original deposit, in which effect_allele and other_allele were swapped and ",
           "beta was a Z-derived value computed with METAL weights in place of sample size. p values are unchanged. ",
           "Variants with pooled effect allele frequency below 0.00005 or above 0.99995 are omitted.\"")
  ), paste0(f, "-meta.yaml"))

  ## ---- comparison with the original deposit ----
  old_f <- file.path(orig_dir, paste0("METAL_", name, "_GWASSSF.tsv.gz"))
  cmp_summary <- NULL
  if (file.exists(old_f)) {
    old <- fread_gz(old_f, select = c("chromosome", "base_pair_location", "effect_allele", "other_allele",
                                      "beta", "effect_allele_frequency", "p_value", "n", "DIRECTION"),
                    colClasses = list(character = c("chromosome", "p_value")))
    old[chromosome == "X", chromosome := "23"]
    old[, chromosome := suppressWarnings(as.integer(chromosome))]
    setnames(old, paste0("old_", names(old)))
    cmp <- merge(out[, .(chromosome, base_pair_location, effect_allele, other_allele,
                         z_score, effect_allele_frequency, p_value, direction, metal_weight)],
                 old, by.x = c("chromosome", "base_pair_location"),
                 by.y = c("old_chromosome", "old_base_pair_location"))
    cmp <- cmp[(old_effect_allele == other_allele & old_other_allele == effect_allele) |
               (old_effect_allele == effect_allele & old_other_allele == other_allele)]
    cmp[, oth_is_true_ea := old_other_allele == effect_allele]
    cmp[, z_oth := fifelse(oth_is_true_ea, z_score, -z_score)]
    cmp[, f_oth := fifelse(oth_is_true_ea, effect_allele_frequency, 1 - effect_allele_frequency)]
    cmp[, beta_refers_to := fifelse(sign(old_beta) == sign(z_oth), "other_allele", "effect_allele")]
    cmp[, eaf_refers_to := fifelse(abs(old_effect_allele_frequency - f_oth) <= abs(old_effect_allele_frequency - (1 - f_oth)),
                                   "other_allele", "effect_allele")]
    cmp[, direction_refers_to := fifelse(old_DIRECTION != direction, "neither (string differs)",
                                 fifelse(oth_is_true_ea, "other_allele", "effect_allele"))]
    cmp[, p_identical := abs(as.numeric(old_p_value) - as.numeric(p_value)) <= 1e-3 * as.numeric(p_value)]
    cmp[, n_is_metal_weight := abs(old_n - metal_weight) < 1]
    cmp_summary <- cmp[z_score != 0 & abs(effect_allele_frequency - 0.5) > 0.02,
                       .N, by = .(beta_refers_to, eaf_refers_to, direction_refers_to, p_identical, n_is_metal_weight)][order(-N)]
    cmp_summary[, pct := round(100 * N / sum(N), 2)]
    message("Original deposit (", basename(old_f), "): which label each column refers to, ",
            nrow(cmp), " of ", nrow(old), " variants matched")
    print(cmp_summary)
    fwrite(cmp_summary, file.path(out_dir, paste0("original_vs_corrected_", a$gcst, ".tsv")), sep = "\t")
    rm(old, cmp); gc()
  }

  data.table(analysis = name, gcst = a$gcst, cohorts = length(a$order),
             variants_raw = n_raw, variants_ge2_cohorts = n_ge2, variants_with_coords = n_coord,
             variants_eaf_0_or_1 = n_eaf01, variants_written = nrow(out),
             lambda_gc = round(median(out$z_score^2, na.rm = TRUE) / qchisq(0.5, 1), 4),
             max_n_eff = max(out$n_eff), ivw_missing = out[is.na(ivw_beta), .N], md5 = md5)
}

qc <- rbindlist(lapply(run_these, function(nm) build(nm, analyses[[nm]])))
print(qc)
fwrite(qc, file.path(out_dir, "redeposit_QC_summary.tsv"), sep = "\t")
