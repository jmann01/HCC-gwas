# Corrected METAL summary statistics: HCC multi-ancestry GWAS

Chinaka I, Schofield A, Amos CI, Roberts LR, Chen VL, Han Y, Hassan M, Shetty S, Mann JP. Multi-ancestry genome-wide association meta-analysis of hepatocellular carcinoma identifies 15 risk loci including MAP3K9, DHRS1, MTTP, and 8q24.21. *Human Genetics and Genomics Advances* 2026;7:100639. https://doi.org/10.1016/j.xhgg.2026.100639

| File | Analysis | Cohorts, in the order of the `direction` string |
|---|---|---|
| GCST90860789.tsv.gz | METAL, all ancestries (15 cohorts) | AoU, MVP-EUR, MVP-AFR, MVP-AMR, KoGES, BBJ, FinnGen, PLCO, BCM, CKBB, UKBB, deCODE, Intermountain, Trépo, TPMI |
| GCST90860790.tsv.gz | METAL, European (7 cohorts) | MVP-EUR, FinnGen, BCM, UKBB, deCODE, Intermountain, Trépo |
| GCST90860791.tsv.gz | METAL, East Asian (4 cohorts) | KoGES, BBJ, CKBB, TPMI |

The MR-MEGA file (GCST90860792) is correct and unchanged.

## What was wrong with the original METAL files

The original files were built from the MungeSumstats-formatted METAL output, with MungeSumstats' A1 (the non-effect allele) written to `effect_allele` and A2 (the effect allele) to `other_allele`. Comparing the original East Asian file with the raw METAL output across all 7,735,435 variants:

| Original column | Refers to | Fix |
|---|---|---|
| beta, standard_error | the allele in `other_allele` (100% of variants) | swap the allele labels |
| effect_allele_frequency | the allele in `other_allele` (100%) | swap the allele labels |
| p_value | — | correct as deposited |
| n | the sum of METAL weights, not a sample size | use `n_eff` from the corrected files |
| DIRECTION | the allele in `other_allele` for 54% of variants and `effect_allele` for 46% | do not use; take `direction` from the corrected files |

DIRECTION is inconsistent because it is METAL's raw string, while MungeSumstats reoriented 46% of variants to the reference genome without updating it.

The original beta was also not a log odds ratio. It was computed as Z / sqrt(2 × W × f × (1 − f)), where W is the METAL weight, so it is on a standardised scale. It is about 1/13 of the log OR.

## Columns in the corrected files (GWAS-SSF v1.0)

| Column | Description |
|---|---|
| chromosome, base_pair_location | GRCh38, 1-based; X = 23 |
| effect_allele, other_allele | All statistics refer to effect_allele |
| beta, standard_error | Approximate log OR derived from the published Z-score: SE = 2 / sqrt(2 f (1 − f) N_eff), beta = Z × SE. Consistent with z_score and p_value |
| effect_allele_frequency | Weighted mean frequency of effect_allele across contributing cohorts (METAL AVERAGEFREQ) |
| p_value | Published sample-size-weighted METAL p value (genomic control applied to each cohort) |
| rsid | dbSNP rsID |
| z_score | Published METAL Z-score for effect_allele |
| n | Total participants (cases + controls) in the cohorts contributing to the variant |
| n_eff | Effective sample size: the sum over contributing cohorts of 4 / (1/cases + 1/controls). Recommended for MAGMA, LDSC and similar methods |
| n_cases, n_controls | Cases and controls in the contributing cohorts |
| n_studies | Number of contributing cohorts (minimum 2) |
| direction | Direction of effect for effect_allele in each cohort, in the order above (? = absent) |
| metal_weight | Sum of METAL weights of the contributing cohorts (the original `n`), kept for reproducibility |
| min_eaf, max_eaf | Range of effect_allele frequency across cohorts |
| ivw_beta, ivw_standard_error, ivw_p_value | Log OR, SE and p value from an inverse-variance-weighted METAL analysis of the same cohorts, with genomic control. Recommended for Mendelian randomisation and other analyses that need effect sizes |
| ivw_het_isq, ivw_het_p_value | Cochran's Q heterogeneity (I², p) from the IVW analysis |

Per-variant counts are computed from the `direction` string and the cohort table below. They assume each cohort's full case and control count applies to every variant it contributes.

Variants present in fewer than two cohorts are excluded, as in the published analysis. Variants whose pooled effect_allele_frequency is below 0.00005 or above 0.99995 are also excluded: METAL reports the frequency to four decimal places, so beta and standard_error cannot be computed for them. The number excluded per file is given in `redeposit_QC_summary.tsv` (`variants_eaf_0_or_1`).

## Cohorts and METAL weights

The published analysis used METAL's sample-size scheme with a fixed weight per cohort. METAL's Z depends only on the relative weights. For 13 of the 15 cohorts the weight is 42.5–43.2 × the effective N, so the published Z-scores are close to those of an effective-N-weighted analysis. The two hospital-based case-control cohorts had relatively lower weights: Trépo (37.7×) and BCM (40.9×). The Z-scores and p values remain valid, but in the European and all-ancestry analyses these two cohorts are weighted about 12% and 4% below strict effective-N weighting.

| Cohort | Ancestry | Cases | Controls | Effective N | METAL weight | Weight / Neff |
|---|---|---:|---:|---:|---:|---:|
| KoGES | EAS | 46 | 72,252 | 184 | 7,819 | 42.5 |
| BBJ | EAS | 1,866 | 195,745 | 7,394 | 317,191 | 42.9 |
| CKBB | EAS | 665 | 75,355 | 2,637 | 113,041 | 42.9 |
| TPMI | EAS | 4,778 | 286,102 | 18,798 | 812,033 | 43.2 |
| MVP-EUR | EUR | 2,852 | 447,587 | 11,336 | 484,820 | 42.8 |
| FinnGen | EUR | 982 | 286,608 | 3,915 | 166,938 | 42.6 |
| BCM (Hassan et al.) | EUR | 1,872 | 2,907 | 4,555 | 186,269 | 40.9 |
| UKBB | EUR | 374 | 396,369 | 1,495 | 63,579 | 42.5 |
| deCODE | EUR | 406 | 396,414 | 1,622 | 69,019 | 42.5 |
| Intermountain | EUR | 81 | 26,333 | 323 | 13,769 | 42.6 |
| Trépo | EUR | 1,649 | 2,391 | 3,904 | 146,992 | 37.7 |
| MVP-AFR | AFR | 977 | 120,676 | 3,877 | 166,079 | 42.8 |
| MVP-AMR | AMR | 630 | 59,146 | 2,493 | 107,087 | 42.9 |
| PLCO | Mixed | 151 | 56,413 | 602 | 25,669 | 42.6 |
| AoU | Mixed | 368 | 291,385 | 1,470 | 62,559 | 42.6 |

## Code

https://github.com/jmann01/HCC-gwas (METAL: HCC_05–07; corrected files: HCC_19).
