# Ecosystem Respiration Equations in Land Models, with Notes for Drylands

Compiled 17 December 2026 from the model documentation in ~/Downloads/ClaudeDownloads (description papers, tech notes and the IBIS 2.6b4 source). It is the equation-level companion to `ecosystem_respiration_approaches.md`. Every equation was taken from those documents, and key equations were checked against rendered page images. Where a document is silent the entry says "not documented"; that does not mean the model lacks the process. Values marked "my calculation" were worked out from a printed equation. Page numbers are PDF pages.

Notation: Reco = Ra + Rh. Ra is autotrophic respiration (maintenance Rm + growth Rg). Rh is heterotrophic respiration (decomposition of litter and soil organic matter). For each pool, Rh = k × C × f(T) × f(W) × other factors.

## Main points for dryland Reco or Rsoil

- Every carbon-cycle model builds Reco from components; none fits it as one flux. The exceptions are two simple options:
  - ISBA-A-gs: RECO = RE25 × min(1, w_g/w_fc) × 2^((T_soil − 25)/10), with w_g the top 1 cm moisture and T_soil at about 20 cm. RE25 is fitted.
  - CARDAMOM/DALEC: Rh is first order with an exponential temperature term and no moisture term.
- Moisture controls Rh only by scaling its rate. The moisture functions differ in four ways that matter in drylands:
  - **Variable.** Matric potential (CLM, CLASSIC), relative water content or saturation (JULES, LPJ, ISBA, ORCHIDEE, GISS Ent, ED2.2, CORPSE, VISIT), water-filled pore space (IBIS, LPJ-GUESS), or precipitation (JSBACH Yasso).
  - **Depth.** From a 1 cm skin layer (ISBA litter), through 10 cm (JULES), 20 cm (ED2.2, ORCHIDEE weighting), 29-30 cm (CLM single-level, GISS Ent) and 50 cm (LPJ, DLEM), to root-zone means (CLASSIC, CABLE).
  - **Dry end.** Some go to zero: CLM5 below −2.5 MPa, CLM4.5/ELM below −10 MPa, GISS Ent at no extractable water, ISBA RECO at w = 0, CORPSE at θ = 0, Yasso as precipitation goes to zero. Others have a floor: 0.25 (LPJ; ORCHIDEE in code), 0.2 (JULES, CLASSIC), 0.1 (JSBACH CBALANCE), 0.05 (ISBA-CC), about 0.04 (LPJmL4), about 0.01 (IBIS and LPJ-GUESS WFPS). Some floors are undocumented (VISIT, ED2.2).
  - **Wet end.** Some decline when wet: JULES, ISBA-CC, CLASSIC (soil C only), IBIS and LPJ-GUESS, CORPSE, ED2.2, VISIT, LPJmL4. Others do not: CLM (only via the optional O2 scalar), LPJ, GISS Ent, ISBA RECO, CBALANCE.
- No model documents a rewetting (Birch) pulse. GISS Ent reports missing Reco pulses after rain at Vaira Ranch.
- Reference temperatures differ: 10 °C (LPJ, VISIT), 15 °C (CLASSIC, IBIS, ED2.2), 25 °C (CLM, JULES, DLEM, ISBA RECO), 30 °C (ORCHIDEE, ISBA-CC, GISS Ent). Base rates are therefore not comparable without conversion.
- Two families share a Lloyd-Taylor form with T0 = −46.02 °C (227.13 K) but different E0:
  - 308.56 K: LPJ core, LPJmL, VISIT, DLEM (DLEM referenced to 25 °C).
  - 190.16 K: LPX-Bern v1.4 (inference about where it enters).
  - 344 K: IBIS (code, referenced to 15 °C).

## Rh temperature and moisture functions, side by side

| Model | Rh temperature function | Rh moisture function f(W) | Moisture variable, depth | Dry end | Wet end |
|---|---|---|---|---|---|
| CLM5.0 | 1.5^((T − 25)/10), per layer | log(Ψmin/Ψ)/log(Ψmin/Ψmax); Ψmin −2.5 MPa, Ψmax −0.002 MPa | Matric potential; per layer or top 29 cm | 0 below −2.5 MPa | No decline (optional O2 scalar, min 0.2) |
| ELM / CLM4.5 (CAS-LSM inherits) | 1.5^((T − 25)/10) | Same form; Ψmin −10 MPa, Ψmax = saturation | As CLM5 | 0 below −10 MPa | No decline |
| LPJ core (LPJ-wsl by inheritance) | exp[308.56 (1/56.02 − 1/(T + 46.02))], ref 10 °C | 0.25 + 0.75 W1 | Available water fraction, 0-50 cm, monthly | 0.25 floor | No decline |
| LPX-Bern v1.4 | Lloyd-Taylor, E0 = 190.16 K | Not documented | Not documented | n/a | n/a |
| LPJmL4 | LPJ Lloyd-Taylor, per layer | 0.0402 − 5.005θ³ + 4.269θ² + 0.719θ | Layer volumetric fraction | About 0.04 | Declines to about 0.02-0.04 at θ = 1 |
| LPJ-GUESS | 0.0326 + 0.00351 T^1.652 − (T/41.748)^7.19 | Linn & Doran WFPS curve (as IBIS) | σ = 100 θ/θmax | About 0.01 | Optimum 60 %, 0.36 at saturation |
| JSBACH 3.2 Yasso | exp(β1 T_air + β2 T_air²) | 1 − exp(γ P) | Several-week mean precipitation | 0 as P → 0 | None |
| JSBACH 3.2 CBALANCE | Q10^((T_soil − 0)/10), soil layer 3 | max(0.1, (w_rel − 0.35)/0.65) | Root-zone relative water | 0.1 floor | None |
| JULES-ES | Q10 2^((T − 298.15)/10) or RothC 47.9/(1 + e^(106/(T − 254.85))) | 0.2 floor up to 1.7 s_w; rises to 1 at s_o = (1 + s_w)/2; then 1 − 0.8(s − s_o) | Unfrozen top-layer (10 cm) saturation fraction | 0.2 floor | Declines; also bare-soil factor 0.6 + 0.4(1 − v) |
| ORCHIDEE | 2^((T − 30)/10), capped at 1 | max(0, min(1, −1.1H² + 2.4H − 0.29)) as intended; code floor 0.25 | Relative humidity, weighted with ζ = 0.2 m | 0 at H ≤ 0.13 (paper); 0.25 (code) | No decline within 0-1 |
| ISBA-CC | 2^((T − 30)/10) | Same quadratic, floor 0.05, peak at field capacity, then down to 0.5 at saturation | θ from wilting point to field capacity; litter 1 cm, SOM root zone | 0.05 | Declines to 0.5 |
| ISBA-A-gs RECO | 2^((T_soil − 25)/10), about 20 cm | min(1, w_g/w_fc) | Top 1 cm | 0 | None |
| CABLE-POP | Lloyd-Taylor (parameters not given) | Trudinger et al. 2016 (not given) | Root-weighted | n/a | n/a |
| CLASSIC | Q10 = 1.44 + 0.56 tanh[0.075(46 − T)], ref 15 °C | Piecewise in log|Ψ|; 1 for 0.04-0.06 MPa; falls to 0.2 at 100 MPa | Matric potential (layer not stated) | 0.2 floor | Soil C to 0.5 at saturation; litter none |
| GFDL LM4.1 (CORPSE) | Vmax(T) (not given; Sulman 2014) | (θ/θsat)³ (1 − θ/θsat)^2.5 | Relative saturation, per layer | 0 (500-yr minimum rate only) | Strong decline to 0 at saturation |
| IBIS | exp[344 (1/61.03 − 1/(T − 227.13))], T in K, ref 15 °C, cap 10 (code) | exp[−(WFPS − 60)²/800] below 60 %; 0.000371 WFPS² − 0.0748 WFPS + 4.13 above | WFPS; litter top layer, soil top 2 layers (code) | About 0.01; combined floor 0.001 | Optimum 60 %, 0.36 at saturation |
| DLEM | Lloyd-Taylor E0 308.56, ref 25 °C; 0 below −10 °C | vwc(vwc − 1)/[vwc(vwc − 1) − (vwc − vwc_opt)²] outside the optimum range | 0-50 cm volumetric | 0 only at vwc = 0 | Declines above the optimum (bound undefined) |
| VISIT | LPJ Lloyd-Taylor, ref 10 °C; 10 cm (litter), 200 cm (humus) | min[WA0 + x/(0.1 + x), AE0 + (1 − x)/(KMAE + 1 − x)], x = MS/WHC | Bucket relative water, upper layer (litter), lower (humus) | WA0 (not given) | Aeration decline |
| GISS Ent | Piecewise linear: 0.046 at ≤ 0 °C, linear to 1 at 30 °C (or Q10 2 referenced to 30 °C) | min(1, REW/0.7) | Relative extractable water, 0-30 cm | 0 | None |
| ED2.2 (EDv3 lineage) | Double logistic (cold, hot) | Double logistic (dry, wet) | Relative moisture (residual to porosity), top 0.2 m | Small, parameter-dependent | Declines |
| CARDAMOM/DALEC | exp(θ T) (inferred form) | None | n/a | n/a | n/a |
| CoLM | Site tests only: 0.6 exp[0.119(T_g − 273.16)] or a constant | None | n/a | n/a | n/a |
| YIBs, SDGVM, OCN, BCC-AVIM2, ISAM, EDv3, INM-CM5, HAL | Not documented in these files | Not documented | n/a | n/a | n/a |

## Forms that look most usable for fitting dryland Reco or Rsoil (my assessment)

The ones that need the fewest unobserved quantities and have explicit dry-end behaviour:

- **ISBA-A-gs RECO** (two parameters, RE25 and Q10, plus field capacity). It is already a whole-ecosystem form, driven by a near-surface water content.
- **GISS Ent**: linear in relative extractable water up to 0.7, with a piecewise-linear temperature function fitted to grassland data. Both are simple to fit to chamber data. The dry anchor (wilting point or hygroscopic point) must be chosen.
- **JULES Fs**: a floor, an optimum and a wet-end decline from one soil property (s_w).
- **Linn & Doran WFPS curve** (IBIS, LPJ-GUESS): no free parameters, but it is relative to total porosity, so coarse dryland soils sit low on the curve.
- **CLM log-Ψ form and CLASSIC log|Ψ| form**: well founded, but they need matric potential, so a retention curve.

What none of these supplies is a pulse after rewetting. To capture the dryland pulses, any of them would need an added rewetting term or a time-since-rain variable.

## Gaps

These documents do not give Rh functions for CABLE-POP, YIBs, SDGVM, OCN, LPX-Bern (moisture), BCC-AVIM2, ISAM, EDv3 (supplement), ED2.2 parameter values (supplement), GFDL Vmax(T) (Sulman et al. 2014), the JSBACH Yasso parameters (Tuomi et al.), the VISIT dry and aeration minima, INM-CM5 and HAL.

Printed equations with likely errors:
- ORCHIDEE and ISBA-CC moisture functions: min and max swapped.
- GISS Ent Q10 equation: the exponent was lost in typesetting.
- ISAM: "/10" missing from the Q10 exponent.
- GFDL leaf Arrhenius: sign error.
- DLEM: the condition for the dry branch is misprinted, and vwc_optmax is undefined.
- LPJmL4: the text says f(θ = 1) = 0.0402, but the polynomial gives 0.023.
- JULES: the clay dependence of the respired fraction (β_R) runs opposite to the text.

Model-by-model detail follows.


## Ecosystem respiration in the CLM family: CLM5.0, ELM, CAS-LSM, CoLM, BCC-AVIM2

Page numbers are PDF page numbers (not the printed page numbers). Key equations were checked against page images where the text extraction was garbled: CLM5 p169 and p202, CLM4.5 p299, and Dai et al. (2004) p4, p6, p7 and p12.


### CLM5.0

**1. Model, version, source.** Community Land Model 5.0 with the default biogeochemistry (BGC) active. Source: CLM5.0 Technical Note (Lawrence et al. 2018), `CLM5.0_TechNote_Lawrence2018`.

**2. Reco structure.**
Reco = Ra + Rh.
- Ra = MR + GR. Maintenance respiration MR = CF_mr_leaf + CF_mr_froot + CF_mr_livestem + CF_mr_livecroot (eq. 17.5, p170). Dead stem and dead coarse root have no maintenance cost (p170).
- Rh is the sum, over every decomposition transition, of the respired fraction rf_u of the carbon flux leaving each upstream pool (CWD, three litter pools and the SOM pools). The cascade is either CLM-CN (4 SOM pools) or Century-based (3 SOM pools) (eqs. 21.1-21.2, p197).
- MR is supplied first from current GPP. Any shortfall is drawn from a storage pool (CS_xs) that may go negative (eqs. 19.1-19.3, p181).

**3. Ra equations.**

*Leaf maintenance (dark) respiration.* This follows Atkin et al. (2016), with acclimation to the previous 10 days of air temperature (eq. 17.1, p169):

CF_mr_leaf = i_atkin,pft + 0.2061 × NS_narea − 0.0402 × t_2m,10days

- NS_narea: leaf N per unit leaf area (gN m−2 leaf).
- t_2m,10days: mean 2 m air temperature over the previous 10 days (°C).
- i_atkin: PFT intercept (Table 17.1, p170). Needleleaf trees 1.499; broadleaf trees 1.756; broadleaf shrubs 2.075; C3 arctic grass, C3 grass and C4 grass 2.196.
- Units of eq. 17.1 are not stated.
- When BGC is active, Rd25 "is calculated from leaf nitrogen as described in (Chapter 17)" (p114), so eq. 17.1 supplies Rd at 25 °C.

The note says "The temperature dependance of leaf maintenance (dark) respiration is described in Chapter 9." There, Rd is adjusted to leaf temperature Tv (K) (eqs. 9.9-9.11, p114):
- C3 plants: Rd = Rd25 × f(Tv) × fH(Tv)
  - f(Tv) = exp[ ΔHa / (298.15 × 0.001 R_gas) × (1 − 298.15/Tv) ]
  - fH(Tv) = {1 + exp[(298.15 ΔS − ΔHd)/(298.15 × 0.001 R_gas)]} / {1 + exp[(ΔS Tv − ΔHd)/(0.001 R_gas Tv)]}
  - For Rd: ΔHa = 46390 J mol−1, ΔHd = 150650 J mol−1, ΔS = 490 J mol−1 K−1 (Table 9.2 and text, p114).
- C4 plants: Rd = Rd25 × Q10^((Tv − 298.15)/10) / {1 + exp[s5 (Tv − s6)]}, with Q10 = 2, s5 = 1.3 K−1, s6 = 328.15 K (eq. 9.13, p114).
- The fallback without BGC is Rd25 = 0.015 Vcmax25 (C3) or 0.025 Vcmax25 (C4) (p114).

*Live stem and live coarse root* (eqs. 17.2-17.3, p169):

CF_mr_livestem = NS_livestem × MR_base × MR_Q10^((T_2m − 20)/10)
CF_mr_livecroot = NS_livecroot × MR_base × MR_Q10^((T_2m − 20)/10)

*Fine root* (eq. 17.4, p169):

CF_mr_froot = Σ_j=1..nlevsoi NS_froot × rootfr_j × MR_base × MR_Q10^((Ts_j − 20)/10)

- NS_x: tissue N (gN m−2).
- MR_Q10 = 2.0.
- T_2m: 2 m air temperature (°C). This is the temperature used for the woody tissues.
- Ts_j: soil temperature of layer j (°C).
- rootfr_j: fraction of fine roots in layer j.
- **MR_base: no value is given in the CLM5 note.** The CLM4.5 note gives 2.525e-6 gC gN−1 s−1 (see the ELM section).
- No moisture factor appears in any MR equation.

*Growth respiration.* GR = 0.11 × the total carbon allocated to new growth on a timestep, after carbon has been spent on N acquisition (FUN) (p170, p172). The value 0.11 is "revised downwards following Atkin et al. 2017". All GR is charged at the time of allocation (grpnow = 1.0) (p170).

**4. Rh equations (Chapter 21, p197-203).**

*Pool decay.* Each pool's potential flux is CF_pot,i = CS_i × k_i × r_total / Δt (eqs. 21.12-21.18, p203). The modifiers combine as:

r_total = r_tsoil × r_water × r_oxygen × r_depth (eq. 21.9, p203)

The flux may then be reduced by mineral-N limitation (section 21.4, p203).

*CLM-CN base rates* (Table 21.1, p200). Values are k_disc1 (d−1, Biome-BGC) / k_disc2 (h−1, CLM-CN):
- Lit1 0.7 / 0.04892
- Lit2 0.07 / 0.00302
- Lit3 0.014 / 0.00059
- SOM1 0.07 / 0.00302
- SOM2 0.014 / 0.00059
- SOM3 0.0014 / 0.00006
- SOM4 0.0001 / 0.000004
- CWD (fragmentation) 0.001 / 0.00004

Respired fractions (Table 21.2, p201): Lit1 0.39, Lit2 0.55, Lit3 0.29, SOM1 0.28, SOM2 0.46, SOM3 0.55, SOM4 1.0. These rates come from microcosm studies "at constant temperature and under moist conditions", so they are treated as unlimited by water (p200).

*Century-based structure.* Turnover times in years (Table 21.3, p201): CWD 4.1; Lit1 0.066; Lit2 0.25; Lit3 0.25; SOM1 0.17; SOM2 6.1; SOM3 270. Respired fractions (Table 21.4, p201): Lit1 0.55, Lit2 0.5, Lit3 0.5, SOM1 "f(txt)" (texture-dependent; the function is not given), SOM2 0.55, SOM3 0.55.

*Which structure is the default.* **The CLM5 note does not say.** It states only that the user chooses between CLM-CN and Century-based "at compile time" (p197). It also says "Soil carbon decomposition processes are unchanged in CLM5" apart from parameter changes (p18).

*Temperature scalar* (eq. 21.5, p202):

r_tsoil = Q10^((T_soil,j − T_ref)/10), with Q10 = 1.5 and T_ref = 25 °C. T_soil,j is the soil temperature of layer j (K).

*Moisture scalar* (eq. 21.6, p202; checked on the page image). The relationship is from Andrén and Paustian (1987):

r_water = Σ_j=1..5 w_soil,j × f(Ψ_j), where:
- f(Ψ_j) = 0 when Ψ_j < Ψ_min
- f(Ψ_j) = log(Ψ_min/Ψ_j) / log(Ψ_min/Ψ_max) when Ψ_min ≤ Ψ_j ≤ Ψ_max
- f(Ψ_j) = 1 when Ψ_j > Ψ_max

The variables are:
- Ψ_j: soil water (matric) potential of layer j (MPa).
- Ψ_min = −2.5 MPa in CLM5. It was −10 MPa in CLM4.5.
- Ψ_max = −0.002 MPa, "nominally at field capacity". It was saturation in CLM4.5.
- w_soil,j: a layer weight that is not defined in the section (inference: the weighting over the top five layers).

Depth: in the single-level model, the temperature and moisture scalars use the average of the top five levels, which the note puts at 29 cm (p202). In the vertically resolved model the scalars are applied per layer (inference from the j index and eq. 21.2).

Dry-end behaviour: the scalar falls linearly in log(−Ψ) and reaches **exactly zero at −2.5 MPa, with no floor**. It is 1 for all Ψ wetter than −0.002 MPa, so there is **no decline at the wet end** within r_water.

*Frozen soil.* Ψ is limited by supercooled water: ψ(T) = −L_f (T − T_f)/(10³ T) (eq. 21.7, p202). The optional "frozen Q10" defaults to the unfrozen Q10, so frozen respiration is limited through the water scalar (p202).

*Oxygen scalar.* r_oxygen is active only in the vertically resolved model when the CH4 submodel is on; otherwise it equals 1. It limits decomposition when O2 supply (1 mol O2 per mol CO2) is insufficient, with a **minimum of 0.2** (p202). This is the only wet-end (anoxia) reduction.

*Depth scalar.* r_depth = exp(−z/z_τ) (eq. 21.8, p202), with z_τ = 10 m in CLM5 (0.5 m in CLM4.5). The note says this "effectively means that intrinsic decomposition rates may proceed as quickly at depth as at the surface" (p203).

*N modifier.* The potential flux is reduced when immobilization demand exceeds mineral N supply (eqs. 21.10-21.11, p203).

**5. Time step.** The modifiers are applied "on each timestep" (p202). The default model timestep is 1800 s (p146). The CLM-CN base rates are tabulated for a 1 h discrete step and converted with k_cont = −log(1 − k_disc1) and k_disc2 = 1 − exp(−k_cont Δt2/Δt1) (eqs. 21.3-21.4, p200).

**6. Page references.** Rd temperature functions and Table 9.2: p114. Eqs. 17.1-17.4: p169. Table 17.1, eq. 17.5 and GR 0.11: p170. GR after FUN: p172. MR supply from storage: p181. Decomposition balance and structure choice: p197. Tables 21.1-21.2: p200-201. Tables 21.3-21.4: p201. Eqs. 21.5-21.8: p202. Eqs. 21.9-21.18: p203.

**7. Dryland notes.**
- Fact: Rh shuts off completely below Ψ = −2.5 MPa. Surface soils in drylands sit below this for long periods, and there is no floor, so the model gives zero decomposition from those layers. The response is linear in log(−Ψ) between −2.5 and −0.002 MPa.
- Fact: the single-level form averages the top 29 cm. Inference: this would damp the pulse from small rain events that wet only the top few cm. The model has no rewetting (Birch) term.
- Fact: plant MR has no moisture factor. Woody MR uses 2 m air temperature, not tissue temperature.


### ELM (E3SM Land Model v1.1; inherits CLM4.5)

**1. Model, version, source.** ELM v1.1 in E3SMv1.1-BGC.
- Sources: CLM4.5 Technical Note (Oleson et al. 2013), `ELM_CLM4.5_TechNote_Oleson2013`; Burrows et al. (2020, JAMES), `ELM_E3SMv1.1-BGC_Burrows2020_JAMES`.
- Burrows et al.: ELM "has as its starting point for development the Community Land Model Version 4.5" (p4).
- Burrows et al. give **no respiration or decomposition equations**. The equations below are the CLM4.5 ones. Whether ELM v1.1 changed any of them is not documented in these sources.

**2. Reco structure.**
- Ra = MR (leaf + live stem + live coarse root + fine root) + GR (eq. 13.50, p271).
- Rh comes from the CLM-CN or Century-based cascade, as in CLM5.
- Burrows et al. list NEE as GPP minus autotrophic respiration, heterotrophic respiration, disturbance and fire (p6). They do not give equations.

**3. Ra equations (CLM4.5 note).**

*Maintenance respiration* (eqs. 13.46-13.49, p270):

CF_mr_leaf = NS_leaf × MR_base × MR_Q10^((T_2m − 20)/10)
CF_mr_livestem = NS_livestem × MR_base × MR_Q10^((T_2m − 20)/10)
CF_mr_livecroot = NS_livecroot × MR_base × MR_Q10^((T_2m − 20)/10)
CF_mr_froot = Σ_j NS_froot × rootfr_j × MR_base × MR_Q10^((Ts_j − 20)/10)

- MR_base = 2.525e-6 gC gN−1 s−1.
- MR_Q10 = 2.0.
- T_2m: 2 m air temperature (°C). Ts_j: soil layer temperature (°C).
- No moisture factor. **No leaf respiration acclimation in CLM4.5**: leaf MR uses the same N-based Q10 form as the other tissues.

*Leaf Rd in the photosynthesis chapter.* With BGC active, Rd25 = 0.2577 × N_a. N_a is leaf N per area (gN m−2); 0.2577 is in µmol CO2 gN−1 s−1 (p202). Rd is then adjusted to leaf temperature with the same f(Tv) fH(Tv) and parameters as in CLM5 (ΔHa 46390, ΔHd 150650, ΔS 490; Table 8.2, p204), and with the C4 form Q10 = 2, s5 = 1.3, s6 = 328.15 K (eq. 8.13, p203). The note does not reconcile this leaf Rd with eq. 13.46.

*Growth respiration.* GR = 0.3 × total carbon in new growth (Larcher 1995), charged at allocation (grpnow = 1) (p271). For crops the growth respiration coefficient changes "from 0.30 to the AgroIBIS value of 0.25" (p368).

*ELM v1.1 change (Burrows et al., p11).* ELM v1.1 adds temporary C, N and P storage pools. Excess carbon under nutrient limitation accumulates in storage "where it is released back to the atmosphere as a first-order loss process with a fixed time constant". This loss replaces CLM4.5's down-regulation of photosynthesis. Its time constant is not given. Inference: this is an extra respiration-like CO2 flux that CLM4.5 does not have.

**4. Rh equations (CLM4.5 note, p290-300).**
- Base rates and respired fractions: identical to the CLM5 values above for both CLM-CN (Tables 15.1-15.2, p295-296) and Century-based (Tables 15.3-15.4, p297-298).
- The structure is chosen at compile time (p290). The CLM4.5 note does not state a default.
- Burrows et al. say the default ELM v1.1 BGC configuration is the **Converging Trophic Cascade (CTC)**, from Thornton et al. (2002) and the CLM-CN lineage (p10). Inference: this corresponds to the CLM-CN cascade, but Burrows et al. do not name the pool structure.
- The alternative configuration is ECA (Equilibrium Chemistry Approximation) nutrient competition (p11). Its decomposition kinetics are not given.

Modifiers: r_total = r_tsoil × r_water × r_oxygen × r_depth (eq. 15.10, p300).
- *Temperature:* r_tsoil = 1.5^((T_soil,j − 25 °C)/10) (eq. 15.5, p298-299). Same as CLM5.
- *Moisture:* the same piecewise log form, eq. 15.6 (p299, checked on the page image), but with **Ψ_min = −10 MPa**. The text then defines Ψ_sat,j instead of Ψ_max, so Ψ_max is saturation. This is confirmed by the CLM5 note: "updated from a saturated value used in CLM4.5".
  - Ψ_sat,j = −9.8e-5 × exp[(1.54 − 0.0095 P_sand,j + 0.0063 (100 − P_sand,j − P_clay,j)) × log(10)] MPa (eq. 15.7, p299). P_sand and P_clay are volume percent.
  - Single-level model: the average of the top five levels (29 cm).
  - Zero below −10 MPa, no floor. The scalar reaches 1 only at saturation, so there is no wet-end decline within r_water.
- *Frozen soil:* ψ(T) = −L_f (T − T_f)/(10³ T) (eq. 15.8, p299). The frozen Q10 defaults to the unfrozen Q10.
- *Oxygen:* as in CLM5 (CH4 submodel on, minimum 0.2) (p300).
- *Depth:* r_depth = exp(−z/z_τ), with **z_τ = 0.5 m** (eq. 15.9, p300).
- *Nutrients:* ELM v1.1 CTC limits decomposition by both N and P immobilization through FPI = actual/potential immobilization (eq. A2), with a P analogue FPI_P (Burrows et al., p49).

**5. Time step.** "On each timestep" (p298). The default timestep is 1800 s (CLM4.5 note, p238). The base rates are given for a 1 h discrete step (p295). Burrows et al. say the nutrient limitation state is "updated for each vegetated soil column during each model timestep" (p11).

**6. Page references.**
- CLM4.5 note: Rd25 = 0.2577 Na at p202; Rd temperature eq. 8.13 at p203; Table 8.2 at p204; eqs. 13.46-13.49 at p270; GR 0.3 at p271; structure choice at p290; Tables 15.1-15.2 at p295-296; Tables 15.3-15.4 at p297-298; eqs. 15.5-15.10 at p298-300; crop GR 0.25 at p368.
- Burrows et al.: ELM origin at p4; NEE definition at p6; CTC default at p10; storage loss and ECA at p11; FPI at p49.

**7. ELM vs CLM4.5 vs CLM5 differences documented in these sources.**

| | CLM4.5 / ELM | CLM5 |
|---|---|---|
| Ψ_min | −10 MPa | −2.5 MPa |
| Ψ_max | saturation (Ψ_sat) | −0.002 MPa |
| z_τ | 0.5 m | 10 m |
| GR fraction | 0.3 | 0.11 |
| Leaf MR | N-based Q10 form | Atkin acclimation |

ELM v1.1 additionally has P limitation of decomposition and the first-order release of excess stored carbon (Burrows et al.).

**8. Dryland notes.**
- Fact: with Ψ_min = −10 MPa, the CLM4.5/ELM moisture scalar keeps decomposition non-zero to much drier soil than CLM5. Because Ψ_max is saturation, the scalar is below 1 at almost all real moisture levels.
- Inference: ELM/CLM4.5 therefore gives a more gradual moisture response across the dryland range, but it is still exactly zero below −10 MPa (no floor).
- Fact: the strong default depth attenuation (z_τ = 0.5 m) concentrates Rh near the surface. Inference: this makes Rh more sensitive to the drying of the upper layers.


### CAS-LSM

**1. Model, version, source.** CAS-LSM, the land component of CAS-FGOALS-g3. Source: Xie et al. (2020, JAMES), `CAS-LSM_Xie2020_JAMES`.

**2-5. Reco structure; Ra and Rh equations; time step.** **Not documented.** CAS-LSM is "an extension of CLM4.5" (p3), and "these processes were developed based on CLM4.5" (p3).
- Table 1 (p3) lists every change relative to CLM4.5. The only biogeochemical change is a new gridded N-fertilizer dataset.
- Other changes: a dissolved inorganic N river-transport scheme (p7), groundwater lateral flow, human water use, frost and thaw fronts from the Stefan equation (calculated daily), anthropogenic heat, and urban water.
- Inference: the respiration and decomposition equations are therefore those of CLM4.5 (see the ELM section: Q10 = 1.5, Ψ_min = −10 MPa, MR Q10 = 2, GR 0.3). The paper does not state this explicitly for respiration.

**6. Page references.** Lineage and Table 1: p3. DIN scheme: p7.

**7. Dryland notes.**
- Fact: the paper gives no respiration formulation.
- Inference: if CLM4.5 decomposition is inherited unchanged, Rh is driven by CLM4.5 layer temperature and matric potential. The groundwater lateral flow and irrigation additions could change soil moisture, and so Rh, in irrigated or groundwater-fed drylands. No respiration-specific dryland treatment is described.


### CoLM (Common Land Model)

**1. Model, version, source.** CoLM, the Beijing Normal University version of the Common Land Model with the two-big-leaf canopy.
- Sources: CoLM Technical Guide (Ji and Dai, 2010), `CoLM_TechnicalGuide_JiDai`; Dai et al. (2004, J. Climate), `CoLM_TwoBigLeaf_Dai2004_JClim`.
- Neither document describes a carbon-cycle (BGC) module with plant pools or soil pools.

**2. Reco structure.** Dai et al. (2004) give the canopy-air CO2 balance (eq. 10, p4; checked on the page image):

C_CO2 ∂c_a/∂t = 0 = −F_c − [A_n]_sun − [A_n]_shade + R_p + R_soil

- Storage C_CO2 is neglected.
- A_n = A − R_d is net leaf assimilation (eq. 19, p6). Leaf dark respiration is therefore inside A_n.
- R_p: non-leaf plant respiration, "taken as zero in this study" (p4).
- R_soil: the CO2 flux from the soil surface to canopy air (p4).
- The Technical Guide lists one output, `respc`, "Respiration (plant+soil)", in mol m−2 s−1 (p44). It does not give equations.
- There are no growth respiration, stem or root maintenance, or litter and SOM pools.

**3. Ra equations.**

*Leaf dark respiration* (Table 1 eq. 24, p6; eq. 30, p7; checked on page images):

R_d = f_d × f_T(T_l)
f_T(T_l) = 2.1^Q10 / {1 + exp[s5 (T_l − s6)]}, where the exponent is Q10 = (T_l − 298.16)/10

- Table 2 defines the "Q10 temperature coefficient" as this exponent (p6). The base is 2.1, so this is effectively a Q10 of 2.1.
- s5 = 1.3 K−1 and s6 = 328.16 K (Table 2, p6).
- T_l: leaf temperature (K), computed separately for the sunlit and shaded big leaves.
- f_d: "dark respiration of leaf at 20 °C (mol m−2 s−1)" (Table 1). Note the inconsistency: f_T has its reference at 298.16 K (25 °C).
- f_d = 0.7 for tropical evergreen broadleaf trees. Table 3 prints the unit as "mmol m−2 s−1", but the same table uses that unit for Vcmax = 68, so it is probably µmol m−2 s−1 (inference). No f_d value is given for black spruce (p11).
- Eq. 30 is labelled "for R_d V_m" (as printed).
- R_d has no explicit soil-water factor. V_m does have one, f_w(θ), but it is not applied to R_d in eq. 24.

*Non-leaf plant respiration.* R_p = 0 (p4).

*Site-test formulas* used at the BOREAS black-spruce site, fitted from Lavigne et al. (1997) (p12; checked on the page image). Both were used in the evaluation runs, not as model defaults:
- R_d = 0.26 × exp[0.07 (T_L − 283.16)]
- R_soil = 0.6 × exp[0.119 (T_g − 273.16)]
- T_g is ground temperature (K). Units are not stated (inference: µmol m−2 s−1).
- At the Amazon site, soil respiration was "taken as a constant 0.22" (µmol m−2 s−1 presumed; printed "mmol") (p11).

*Growth respiration.* Not documented.

**4. Rh equations.** **Not documented.** There are no decomposition pools. Soil respiration in Dai et al. (2004) is either a constant or an exponential in ground temperature with no moisture term (p11-12).

**5. Time step.** The leaf and canopy fluxes are computed every model step. "The CoLM usually uses the time step at 30 minutes", and the namelist example has deltim = 1800 (Technical Guide p26, p18).

**6. Page references.**
- Dai et al. 2004: eq. 10 and the R_p/R_soil definitions at p4; Table 1 eqs. 19 and 24 and Table 2 at p6; eqs. 29-30 and the f_w(θ) eq. 34 at p7; Table 3 (f_d) and constant R_soil at p11; Lavigne fits at p12.
- Technical Guide: respc output at p44; s5/s6 parameter list (trda/trdm) at p40.

**7. Dryland notes.**
- Fact: CoLM as documented here has no prognostic soil respiration. R_soil is prescribed (a constant, or an exp(0.119 T_g) fit) with no moisture dependence, and leaf R_d has no water-stress term.
- Inference: the only forms usable in drylands are the temperature-only exponentials. These would need an external moisture function for dry soils.


### BCC-AVIM2

**1. Model, version, source.** BCC-AVIM2.0, the land component of BCC-CSM2-MR for CMIP6.
- Sources: Li et al. (2019, J. Meteor. Res.), `BCC-AVIM2_Li2019_JMR`; Wu et al. (2019, GMD), `BCC-AVIM2_BCC-CSM_Wu2019_GMD`.

**2. Reco structure (described in words only).**
- Ra: maintenance respiration "separately calculated for leaves, stems, and roots", plus growth respiration (Li et al. p9).
- Rh: litter on the surface and in the soil is divided into **eight carbon pools** "according to the timescale of carbon decomposition of each pool and the transfers between different pools based on the works of Parton et al. (1988) and Cao and Woodward (1998)" (Li et al. p2). Wu et al. describe these as similar to CEVSA (Cao and Woodward 1998) and call the flux the "heterogeneous respiration of soil microbes" (p7).
- Wu et al. Table 3 (p7) lists "Soil carbon decomposition module" only as a BCC-AVIM1.0 component. Inference: decomposition is unchanged in version 2.0.
- Li et al. evaluate the simulated RECO against GBAF data (p16).

**3. Ra equations.**
- Maintenance respiration depends on the separate biomass of each tissue and "a temperature dependent Q10 factor" (Li et al. p9). **The equation, Q10 value, base rate and temperature variable are not documented.**
- Growth respiration is 25% of (GPP − maintenance respiration), for each biomass pool (Li et al. p9).

**4. Rh equations.** **Not documented.** Only the eight-pool structure and its Parton et al. (1988) / CEVSA basis are stated. There are no rate constants, temperature function or moisture function. Litterfall is "a function of temperature, water stress, and turnover rates", with leaf turnover times of 0.75-2 yr, stem 2.5-50 yr and root 1-8 yr (Li et al. p9). These are vegetation-to-litter turnover, not decomposition.

**5. Time step.** Not documented.

**6. Page references.**
- Li et al. 2019: eight pools at p2; MR, GR 25% and litterfall at p9.
- Wu et al. 2019: CEVSA basis, heterotrophic respiration and Table 3 at p7.

**7. Dryland notes.**
- Fact: no respiration equations are given, so no dryland-relevant moisture or temperature function can be taken from these sources.
- Fact: the allocation scheme uses root-weighted soil wetness W = Σ W_i × Rootf_i (Li et al. eq. 18, p9).
- Inference: CEVSA-type moisture functions would have to come from Cao and Woodward (1998), which is not among these documents.


## Ecosystem respiration in the LPJ family, SDGVM and OCN

Page references are PDF page numbers, with the journal page in brackets where it helps. "My calculation" marks numbers I worked out from a documented equation. The source documents do not contain them.


### LPJ core (LPJ-DGVM)

**1. Model, version, source.** LPJ-DGVM as described by Sitch et al. (2003), *Global Change Biology* 9, 161-185. File: `LPJ_Sitch2003_GCB` (25 PDF pages; PDF page = journal page − 160).

**2. Reco structure.**
- Ra = Rm + Rg, where Rm is the sum of leaf, sapwood and fine-root maintenance respiration. Heartwood does not respire because it is not in the sum. Rg is growth respiration.
- Rh = Φlitter + Φinter + Φslow: CO2 from the litter pools (per PFT, above- and below-ground) and from the intermediate and slow SOM pools (eq. 48, p. 12).
- Reco = Rm + Rg + Rh. This sum is my inference: the paper defines Ra and Rh separately and never writes Reco as a total.
- Daytime leaf respiration Rd is also part of the photosynthesis scheme. It is set as a fraction of Rubisco capacity, a = 0.015 (C3) and 0.02 (C4) (Table 3, p. 6), and GPP is obtained by adding daytime respiration back to net daytime photosynthesis (p. 9).

**3. Ra equations** (eqs. 22-25, p. 9 [169]; image checked).

- Rleaf = r × (Cleaf / cnleaf) × φ × g(T)
- Rsapwood = r × (Csapwood / cnsapwood) × g(T)
- Rroot = r × (Croot / cnfineroot) × φ × g(Tsoil)
- Temperature function (eq. 23), a modified Arrhenius form after Lloyd & Taylor (1994):
  g(T) = exp[ 308.56 × ( 1/56.02 − 1/(T + 46.02) ) ], with T in °C.
  - In Lloyd-Taylor terms: E0 = 308.56 K, T0 = −46.02 °C (227.13 K), and Tref = 10 °C, because 56.02 = 10 + 46.02. So g(10 °C) = 1.
  - Implied Q10 (my calculation): 3.31 from 0 to 10 °C, 2.30 from 10 to 20 °C, and 1.85 from 20 to 30 °C. The paper gives this decline in apparent Q10 as the reason for preferring this form to a fixed Q10.
- Symbols:
  - r: PFT-specific tissue respiration rate at 10 °C, in g C g N⁻¹ day⁻¹. Table 3 gives 0.066, and 0.011 for TrBE and TrBR (tropical PFTs) (p. 6).
  - C: tissue carbon of the average individual.
  - cn: tissue C:N ratio. cnleaf = 29, cnsapwood = 330, cnroot = 29 (Table 3, p. 6).
  - φ: leaf phenological status (fraction of full leaf cover). It is applied to leaf and root, not to sapwood.
- Temperature used:
  - T is air temperature for above-ground tissues.
  - Tsoil is soil temperature for roots.
  - Tsoil is computed at 0.25 m depth from a damped, lagged sinusoid of monthly air temperature, with a moisture-dependent thermal diffusivity (Appendix eqs. A1-A3, pp. 24-25; texture diffusivities in Table 4, p. 7).
- Scaling: rates are scaled by tissue N, as C/cn. There is no soil-moisture factor on maintenance respiration.
- Totals: Rm = { Σ over d = 1..365 of (Rleaf + Rsapwood + Rroot) } × P, where P is population density (eq. 24).
- Growth respiration: 25 % of (GPP − Rm), so NPP = 0.75 × (GPP − Rm) (eq. 25, p. 9). This is equivalent to Rg = NPP/3 (my arithmetic).

**4. Rh equations** (eqs. 43-48, p. 12 [172]; image checked).

- Pools and base rates at 10 °C (p. 11 and Table 3, p. 6):

  | Pool | k10 (yr⁻¹) | τ10 (yr) |
  |---|---|---|
  | litter (above- and below-ground, per PFT) | 0.35 | 2.86 |
  | intermediate SOM | 0.03 | 33.3 |
  | slow SOM | 0.001 | 1000 |

- Monthly rate (eq. 44): k = (1/τ10) × g(T) × f(W1) / 12.
- Temperature function: the same Lloyd-Taylor g(T) as eq. 23, with E0 = 308.56 K and T0 = −46.02 °C.
  - Above-ground litter uses air temperature.
  - Below-ground litter and SOM use soil temperature (at 0.25 m; Appendix, p. 25).
- Moisture function (eq. 43, from Foley 1995): f(W1) = 0.25 + 0.75 × W1.
  - W1 is the average moisture status of the upper soil layer in that month.
  - The upper layer is 0.5 m thick (p. 7).
  - W1 is volumetric water content expressed as a fraction of available water-holding capacity, i.e. 0 at wilting point and 1 at field capacity (p. 7, below eq. 10).
  - Dry end: f = 0.25 at wilting point. This is a floor; the rate does not go to zero.
  - Wet end: f is linear, with its maximum of 1 at field capacity. There is no wet-end decline and no O2 term.
- No frozen-soil, depth or N modifiers are documented.
- First-order kinetics (eqs. 45-47): dC/dt = −kC. The carbon decomposed per month is C0 × (1 − e^(−k)).
- Partitioning of decomposed litter:
  - 70 % goes to the atmosphere as CO2 (fair = 0.7).
  - The other 30 % goes to the soil, split 98.5 % (finter) to the intermediate pool and 1.5 % (fslow) to the slow pool.
  - All carbon decomposed from the SOM pools is respired, since Rh = Φlitter + Φinter + Φslow.

**5. Time step.**
- Maintenance respiration is computed daily (p. 5 and p. 9).
- Growth respiration and NPP are computed annually (p. 9).
- Decomposition and Rh are computed monthly (eq. 44, p. 12).
- Soil water is updated daily (p. 7).

**6. Page references.**
- Eqs. 22-25: p. 9
- Table 3 (r, cn, τ, f values): p. 6
- Soil layers and W1 definition: p. 7
- Pool rates: p. 11
- Eqs. 43-48: p. 12
- Soil temperature (A1-A3): pp. 24-25

**7. Dryland notes.**
- Fact: the moisture scalar never falls below 0.25, even at wilting point, and it uses the mean water status of a 0.5 m layer averaged over a month.
- Inference: Rh will not shut down in dry soil, and the model cannot produce rewetting pulses. A thin, rapidly drying surface will be smoothed over by the 0.5 m bucket.
- Fact: Rm has no moisture dependence at all. Root respiration uses Tsoil at 0.25 m, and leaf and sapwood respiration use air temperature.


### LPJ-wsl

**1. Model, version, source.** LPJ-wsl v2.0, described by Calle & Poulter (2021), *GMD* 14, 2575-2601. File: `LPJ-wsl_Calle2021_GMD`.
- It is based on LPJmL v3.0 and branched off LPJmL around 2010. It is not LPJmL4 (p. 3 [2577]).
- No nutrient cycles in this version (p. 3).

**2. Reco structure.** As LPJ core. The paper says turnover rates, tissue C:N ratios and "other parameters not explicitly commented on here" are unchanged from Sitch et al. (2003) (p. 3). The new feature is age classes: respiration is simulated per PFT within each age class (p. 3).

**3. Ra equations.** Not documented in this paper. It states only that photosynthesis and respiration occur at daily time steps (p. 3). Inference: as LPJ core, through the Sitch (2003) parameters it says it keeps.

**4. Rh equations.** Not documented. Because the code derives from LPJmL v3.0, the soil scheme may differ from LPJ core (for example in soil layering). The paper does not describe it, so I cannot confirm which form is used.

**5. Time step.** Daily for photosynthesis and respiration (p. 3).

**6. Page references.** Model description and inheritance: p. 3 [2577].

**7. Dryland notes.** The paper gives no respiration or moisture function, so nothing can be stated as fact for dry soils. Inference: if it keeps the LPJ/LPJmL3 forms, the LPJ core dryland notes apply.


### LPX-Bern

**1. Model, version, sources.** LPX-Bern (Land surface Processes and eXchanges), based on LPJ.
- `LPX-Bern_Ncycle_XuRi2008_GCB`: Xu-Ri & Prentice (2008), *GCB* 14, 1745-1764. Describes the DyN nitrogen module in LPJ (PDF page = journal page − 1744).
- `LPX-Bern_Lienert2018_BG`: Lienert & Joos (2018), *BG* 15, 2909-2930. Describes LPX-Bern v1.4 and its parameter calibration (PDF page = journal page − 2908).
- `LPX-Bern_v1.4_Joos2020_BG`: Joos et al. (2020), *BG* 17, 3511-3543. Describes LPX-Bern v1.4N (PDF page = journal page − 3510).

**2. Reco structure.** As LPJ core: tissue maintenance plus growth respiration, and litter plus fast and slow soil pools.
- Joos (2020) lists seven C and N pools per PFT: leaf, sapwood, heartwood, fine root, above-ground leaf litter, above-ground woody litter and below-ground litter. Separate soil organic C pools receive litter from all PFTs (p. 5 [3515]).
- Peatland PFTs and peat soils are included (Lienert p. 3; Joos p. 5). Their respiration is not described in these documents.

**3. Ra equations.** As LPJ core, with one documented change (Xu-Ri 2008, Table 3 eq. 5, p. 4 [1748]; image checked):
- Rleaf = r × Cleaf / CtoN_leaf_new × φ × g(T)
- Rroot = r × Croot / CtoN_root_new × φ × g(Tsoil)
- Rsapwood = r × Csapwood / CtoN_sapwood_new × g(T)
- The fixed tissue C:N of LPJ core (eq. 22) is replaced by C:N ratios recalculated each year after N allocation. Tissue N therefore varies with N uptake.
- Relative C:N ratios between tissues are fixed: rcton_LS = 0.145 (leaf/sapwood) and rcton_LR = 0.86 (leaf/root) (p. 4).
- When N uptake falls short of demand, NPP is reduced proportionally (Xu-Ri p. 3; Joos p. 6).
- g(T), r, growth respiration: as LPJ core. None of the three documents restates them.

**4. Rh equations.** As LPJ core in structure, with these documented differences:
- Temperature sensitivity is recalibrated. Lienert & Joos (2018), Table 1 (p. 4 [2912]), list "E0,hr, temperature sensitivity of heterotrophic respiration (K)":
  - 308.56 in LPX v1.2 (the LPJ core value)
  - 190.16 in LPX v1.4 (best guess)
  - The gross land-use ensemble's median was 151 K (p. 9 [2917]).
  - Inference: this E0 replaces 308.56 in the Lloyd-Taylor g(T) for Rh only, with T0 still 46.02. The paper does not write the equation.
  - With E0 = 190.16 the implied Q10 is 2.09 (0-10 °C), 1.67 (10-20 °C) and 1.46 (20-30 °C) (my calculation, using the inferred form).
- Other changed parameters (Table 1, p. 4):

  | Parameter | LPX v1.2 | LPX v1.4 | LPJ core |
  |---|---|---|---|
  | fatm: fraction of litter decomposition flux going directly to the atmosphere | 0.6 | 0.6503 | 0.7 |
  | fslow: fraction of litter decomposition flux going to the slow soil pool | 0.015 | 0.009512 | n/a |
  | ksoil,tune: "tuning factor for soil decay", affecting residence time of both fast and slow soil pools | 0.7 | 0.7965 | n/a |

  How ksoil,tune enters the rate equation is not documented.
- N base rates (Xu-Ri p. 5 [1749]): the DyN module gives the litter N pool a mineralisation rate at 10 °C of 0.35 yr⁻¹, and the two soil N pools 0.03 and 0.001 yr⁻¹ (τ10 = 2.86, 33.3 and 1000 yr). These match the LPJ core carbon rates.
- Moisture function: not documented in these documents.
  - Joos (2020) says LPX-Bern uses vertically resolved soil hydrology, heat diffusion and an interactive thawing-freezing scheme (Wania et al. 2009) (p. 5). It does not say which layer or moisture variable drives decomposition, or whether frozen soil suppresses it.
  - Xu-Ri (2008) uses WFPS (water-filled pore space) in a single 0-50 cm layer for nitrification, denitrification and soil aeration (Table 7, p. 7 [1751]). WFPS is not given as a control on C decomposition.
  - In Xu-Ri, soil heterotrophic CO2 respiration is used only as a proxy for labile C in denitrification (p. 8).
- O2 and N modifiers on C decomposition: not documented.

**5. Time step.** DyN N processes are daily (Xu-Ri Table 7, p. 7: minimum time step 1 day). Respiration time step is not restated in these documents (as LPJ core inferred).

**6. Page references.**
- Xu-Ri 2008: Table 3 eq. 5, p. 4; litter and soil N rates, p. 5; WFPS and layer, p. 7
- Lienert 2018: model description, p. 3; Table 1, p. 4; E0,hr ensemble result, p. 9
- Joos 2020: model description, pp. 5-6

**7. Dryland notes.**
- Fact: v1.4 lowers the Rh temperature sensitivity a lot (E0 from 308.56 to 190.16 K), so Rh responds less to warming than in LPJ core.
- Fact: the documents give no decomposition moisture function, and the move to multi-layer hydrology means the LPJ core 0.25 + 0.75 W1 form and its layer cannot be assumed.
- Inference: for dryland use you would need the LPX-Bern code or a model-description paper (for example Spahni et al. 2013 or Stocker et al. 2013). Those are not among these documents.


### LPJmL4

**1. Model, version, source.** LPJmL4 (version 4.0), described by Schaphoff et al. (2018), *GMD* 11, 1343-1375 (Part 1: model description). File: `LPJmL4_Schaphoff2018_GMD` (PDF page = journal page − 1342).
- Parameter tables S4, S6 and S7 are in the supplement and are not in this document.

**2. Reco structure.**
- Ra = Rleaf + Rsapwood + Rroot + Rg.
- Rh = Rh,litter + Rh,fastSoil + Rh,slowSoil (eq. 93, p. 14).
- Litter pools are leaf, root and wood, per PFT/CFT. Soil has fast and slow pools in each soil layer (p. 13).
- Reco as their sum is my inference.

**3. Ra equations** (eqs. 43-47, pp. 7-8 [1349-1350]). These differ from LPJ core as follows.
- Rsapwood = P × rPFT × k × (Csapwood,ind / CNsapwood) × g(Tair) (eq. 43)
- Rroot = P × rPFT × k × (Croot,ind / CNroot) × g(Tsoil) × phenPFT (eq. 44)
  - k is "the value proposed by Sprugel et al. (1995)". Its value is not given in the main text.
  - P is the mean number of individuals per unit area.
  - rPFT is the PFT-specific rate at 10 °C, in g C g N⁻¹ day⁻¹. Values are in Table S6, not in this document.
  - phenPFT is the phenology from the growing season index: phen = fcold × flight × fwater × fheat (eq. 41).
- g(T): as LPJ core (eq. 45, p. 8). T is air temperature for sapwood and soil temperature for roots.
- Soil temperature is computed per layer from 1-D heat conduction, with at least 4 sub-steps per day and freezing and thawing (p. 5).
- Leaf respiration differs from LPJ core. It is not the tissue-N form; it is tied to Rubisco capacity:
  - Rleaf = Vm × b (eq. 46), with b = 0.015 (C3) and 0.035 (C4) (p. 7).
  - Dark respiration: Rd = (1 − daylength/24) × Rleaf (eq. 37, p. 7).
- Growth respiration: NPP = (1 − rgr) × (GPP − Rleaf − Rsapwood − Rroot), with rgr = 0.25 (eq. 47, p. 8). This is as LPJ core.
- No moisture factor on Rm.

**4. Rh equations** (eqs. 90-96, p. 14 [1356]; image checked).
- First-order decay per soil layer l, integrated over Δt = 1 day:
  - C(t+1,l) = C(t,l) × exp(−k(l) × Δt) (eq. 91)
  - Carbon decomposed = C(t,l) × (1 − exp(−k(l) × Δt)) (eq. 92)
- Root litter and soil pools (eq. 94): k(l,PFT) = (1/τ10,PFT) × g(Tsoil(l)) × f(θ(l)).
- Base rates (p. 14):

  | Pool | Base rate (a⁻¹) |
  |---|---|
  | root litter (all PFTs) | 0.3 |
  | fast soil | 0.03 |
  | slow soil | 0.001 |
  | leaf and wood litter | PFT-specific (Brovkin et al. 2012); values in Table S7, not in this document |

  The root-litter rate is 0.3, whereas LPJ core used 0.35.
- Temperature:
  - Fast soil, slow soil, leaf litter and root litter use the Lloyd-Taylor g(Tsoil) of eq. 45, with LPJ core constants.
  - Wood litter uses a Q10 form instead (eq. 95): kwood,PFT = Q10wood,litter^((Tsoil − 10)/10). The Q10 values are in Table S7, not in this document.
  - The document does not say which layer's Tsoil the leaf and wood litter use.
- Moisture function (eq. 96, after Schaphoff et al. 2013):
  f(θ) = 0.0402 − 5.005 θ³ + 4.269 θ² + 0.719 θ
  - θ(l) is "the soil volume fraction of the layer l". The text says rates are maximal at field capacity and decline for higher θ "to 0.2".
  - Dry end: f = 0.0402 at θ = 0. This is a small nonzero floor.
  - Shape (my calculation): f ≈ 0.31 at θ = 0.2, 0.84 at θ = 0.5, and a maximum of about 0.94 near θ ≈ 0.64.
  - Wet end: the document says f is 0.0402 at θ = 1 because of oxygen limitation. The polynomial gives 0.023 at θ = 1 (my calculation), so the text and the equation disagree slightly.
  - The document does not make clear whether θ is relative to saturation or to field capacity.
- Soil layers: five hydrologically active layers of 0.2, 0.3, 0.5, 1 and 1 m (p. 15). Soil C is distributed vertically with a log-log profile (eq. 97).
- Partitioning of decomposed litter: as LPJ core. 70 % goes to the atmosphere; the remainder goes 98.5 % to fast soil and 1.5 % to slow soil (p. 14).
- No N modifier (this version has no N cycle). Freezing enters only through soil temperature and frozen water.

**5. Time step.** Maintenance respiration is daily (p. 7). Decomposition is daily (Δt = 1 day, eq. 91). Soil temperature has at least 4 sub-steps per day (p. 5).

**6. Page references.**
- Eqs. 37 and 43-44: p. 7
- Eqs. 45-47: p. 8
- Soil temperature: p. 5
- Pools: p. 13
- Eqs. 90-96: p. 14
- Soil layers: p. 15

**7. Dryland notes.**
- Fact: the moisture scalar is a cubic in layer volumetric water content with a floor of about 0.04 at θ = 0. It falls to about 0.3 at θ = 0.2 and peaks around θ ≈ 0.64.
- Inference: as a function of absolute volumetric water content, most dryland soils sit on the steep low part of this curve, so Rh is highly sensitive to small changes in moisture.
- Fact: decomposition is resolved by layer, with a 0.2 m top layer. Inference: the surface responds to wetting faster than in LPJ core, but there is no explicit rewetting-pulse term.


### LPJ-GUESS

**1. Model, version, source.** LPJ-GUESS C-N version, developed from the C-only standard version 2.1, as described by Smith et al. (2014), *BG* 11, 2027-2054. File: `LPJ-GUESS_Smith2014_BG` (PDF page = journal page − 2026).

**2. Reco structure.**
- Ra: leaf respiration plus sapwood and fine-root maintenance respiration, plus growth respiration. Heartwood does not respire (p. 24 [2050]).
- Rh: CO2 released by decomposition of 11 CENTURY-type SOM pools (p. 3 [2029]; Appendix C, p. 25):
  - surface metabolic litter, surface structural litter
  - fine woody debris, coarse woody debris
  - surface microbial, surface humus
  - soil metabolic litter, soil structural litter
  - soil microbial, slow SOM, passive SOM
- Reco as their sum is my inference.

**3. Ra equations** (Appendix B2, p. 22 [2048]). These differ from LPJ core as follows.
- Leaf respiration scales linearly with Vmax. The coefficient is not given here.
- Fine-root and sapwood maintenance respiration depend on N content and follow a modified Arrhenius (Lloyd & Taylor 1994) temperature dependence.
  - The equation and its constants are not written in this document. Inference: as LPJ core g(T).
  - The temperature used (air or soil, and which layer) is not documented here.
- Base respiration rate at 10 °C (Table B2, p. 24 [2050]), in g C g N⁻¹ day⁻¹: boreal 1, temperate 1, tropical 0.15.
- Growth respiration: "one-third of NPP" (p. 22). This equals LPJ core's 25 % of (GPP − Rm) (my arithmetic).
- No moisture factor on Ra is documented.

**4. Rh equations** (Appendix C3, eqs. C4-C8, pp. 25-26 [2051-2052]; image checked).
- Rate equation (C4): dCj/dt = −kj,max × f(Tsoil) × f(W) × f(S) × Cj.
- Temperature (C5, Comins & McMurtrie 1993):
  f(Tsoil) = 0.0326 + 0.00351 × Tsoil^1.652 − (Tsoil / 41.748)^7.19, with Tsoil in °C.
  - The document describes it as a 0-1 scalar and does not say how negative Tsoil is handled.
  - Shape (my calculation): 0.033 at 0 °C, 0.19 at 10 °C, 0.52 at 20 °C, 0.91 at 30 °C, about 1.0 at 35 °C, 0.85 at 40 °C and 0.21 at 45 °C.
  - So there is a high-temperature optimum near 35 °C, with a steep decline above it.
  - The soil depth of Tsoil is not documented in this paper.
- Moisture (C6, after Friend et al. 1997):
  - f(W) = 0.000371 σ² − 0.0748 σ + 4.13, for σ ≥ 60
  - f(W) = exp[ −(σ − 60)² / 800 ], for σ < 60
  - σ = 100 × θ / θmax (C7) is a proxy for percentage water-filled pore space. θ is current soil water content and θmax is saturation capacity as a proportion of soil column depth (from Cosby et al. 1984).
  - Dry end: f = 0.011 at σ = 0 (my calculation). Effectively near zero with no hard floor; the Gaussian never reaches exactly zero.
  - Shape (my calculation): 0.14 at σ = 20, 0.61 at σ = 40, and 1.0 at the optimum σ = 60.
  - Wet end: f declines to 0.52 at σ = 80 and 0.36 at saturation (σ = 100).
  - The two branches do not quite meet at σ = 60: 1.0 versus 0.978 (my calculation).
  - The document does not say which layer θ refers to. The hydrology has two layers, 0.5 m and 1 m (p. 22).
- Texture (C8): f(S) = 1 − 0.75 × S, where S is the soil silt-plus-clay fraction.
- N modifier: if mineral N (Navail) cannot meet the immobilisation demand of all pools, decay rates are reduced proportionately so that net immobilisation equals Navail (p. 25).
- Litter split (C9): metabolic fraction Fm = 0.85 − 0.013 × λ × cn, where λ is lignin fraction of C (leaves 0.20, fine roots 0.16) and cn is the C:N of incoming litter (p. 26).
- Base decay rates kmax (Table C1, p. 27 [2053]), in day⁻¹:

  | Pool | kmax (day⁻¹) |
  |---|---|
  | surface metabolic litter | 3.8 × 10⁻² |
  | surface structural litter | 9.5 × 10⁻³ |
  | fine woody debris | 1.1 × 10⁻² |
  | coarse woody debris | 2.2 × 10⁻³ |
  | surface microbial | 2.7 × 10⁻² |
  | surface humus | 4.8 × 10⁻⁴ |
  | soil metabolic litter | 7.0 × 10⁻² |
  | soil structural litter | 1.9 × 10⁻² |
  | soil microbial | 4.2 × 10⁻² |
  | slow SOM | 1.7 × 10⁻³ |
  | passive SOM | 3.9 × 10⁻⁶ |

- Not documented in this paper: the fraction of each inter-pool transfer that is respired as CO2, and any lignin or anaerobic modifiers on k beyond f(S).

**5. Time step.** Daily for photosynthesis and respiration (p. 2 [2028]) and for decomposition (p. 25). Litter from turnover enters the SOM pools on the first day of the next year (p. 26).

**6. Page references.**
- Model overview: pp. 2-3
- Respiration text: p. 22
- Base respiration rates (Table B2): p. 24
- Eqs. C4-C7: p. 25
- Eqs. C8-C9: p. 26
- Table C1: p. 27

**7. Dryland notes.**
- Fact: the moisture scalar is a Gaussian in relative saturation, centred on 60 % and falling to about 0.01 at σ = 0. Rh can therefore approach zero in very dry soil, unlike LPJ core's 0.25 floor.
- Fact: f(Tsoil) peaks near 35 °C and drops steeply above it. Inference: in hot drylands this could suppress modelled Rh at high soil temperatures.
- Inference: σ is relative to saturation, not field capacity, so coarse soils with high θmax may sit at low σ much of the time. The layer used is undocumented here.


### SDGVM

**1. Model, version, sources.** Sheffield Dynamic Global Vegetation Model.
- `SDGVM_Woodward2004_BiolRev`: Woodward & Lomas (2004), *Biol. Rev.* 79, 643-670 (PDF page = journal page − 642).
- `SDGVM_Walker2017_GCB`: Walker et al. (2017), *GCB*, accepted manuscript. Page numbers below are PDF pages.

**2. Reco structure.**
- Woodward & Lomas give only the top-level budget (Table 1, p. 6 [648]):
  - NBP = GPP − Rp − Rs − O (T1)
  - NPP = GPP − Rp (T2)
  - Rp is plant respiration, Rs is heterotrophic respiration, and O is other C losses (fire, mass removal). Rd (day respiration) appears in the GPP equation (T3).
- Soil carbon and nitrogen come from "part of the CENTURY model (Parton et al., 1993)", with litter entering soil fractions defined by turnover times (p. 6).
- Reco = Rp + Rs is my inference. The paper compares "ecosystem respiration" with flux-tower data (Fig. 9) without giving it as an equation.

**3. Ra equations.** Not documented.
- Woodward & Lomas say only that plant respiration "is constrained by plant nitrogen, biomass and temperature" (p. 12 [654]).
- Walker (2017) covers Vcmax,25 temperature scaling and mentions leaf respiration only inside the LUNA hypothesis (pp. 10-11). It gives no respiration equations or parameters.
- No growth-respiration fraction is given.

**4. Rh equations.** Not documented.
- Woodward & Lomas say soil respiration "is controlled by temperature and water supply (Parton et al., 1993), the rate of supply of litter and its quality (C:N ratio)" (p. 12 [654]).
- No temperature function, moisture function, moisture variable, layer or base rates are given.
- Inference: CENTURY-type controls. They cannot be specified from these documents.

**5. Time step.** Typically daily. Monthly climate is disaggregated using a rainfall weather generator (Woodward & Lomas p. 6 [648]; Walker p. 7).

**6. Page references.**
- Woodward & Lomas: Table 1 and the CENTURY statement, p. 6; respiration statements, p. 12
- Walker 2017: model description, p. 7; Vcmax temperature scaling, pp. 10-11

**7. Dryland notes.** Neither document gives a usable respiration formulation. Fact: daily precipitation is generated stochastically from monthly totals and rain-day counts (Woodward & Lomas p. 6). Inference: this would affect the timing of moisture-driven Rs pulses at a site, but the response function itself is undocumented here.


### OCN (O-CN)

**1. Model, version, source.** O-CN, described by Zaehle & Friend (2010), *GBC* 24, GB1005 (Part 1: model description and site evaluation). File: `OCN_Zaehle2010_GBC` (14 PDF pages; a cover page comes first, so PDF page = "n of 13" + 1).
- O-CN is based on ORCHIDEE (Krinner et al. 2005), with N cycling added.
- The full equations are in the auxiliary Text S1 and Tables S1-S2. These are not in this document.

**2. Reco structure** (pp. 3-4).
- Nine vegetation pools: foliage, fine roots, above- and below-ground sapwood and heartwood, fruit, labile store and long-term store.
- Six litter pools: above- and below-ground metabolic, structural and woody litter.
- Four SOM pools of differing decomposability.
- Autotrophic respiration draws on the labile C pool. Heterotrophic respiration comes from CENTURY-style litter and SOM decomposition (Parton et al. 1993; Kirschbaum & Paul 2002) (p. 5).
- Reco = Ra + Rh is my inference.

**3. Ra equations.** Not written out.
- Autotrophic respiration depends on tissue N concentration, after Ryan & Waring (1992) and Sitch et al. (2003) (p. 4).
- Long-term acclimation is controlled mainly by changing tissue N investment (p. 4).
- A maintenance respiration coefficient rm (respiration rate per unit tissue N) exists and is one of the most influential parameters for NPP in the sensitivity analysis. Its value is not given in the main text (Fig. 6, p. 9).
- No temperature function, temperature variable or growth-respiration fraction is given.

**4. Rh equations.** Not written out.
- Litter decomposition rate depends on litter N through an assumed tissue N-lignin relationship (p. 5).
- SOM C:N falls as soil mineral N rises (Parton et al. 1993) (p. 5).
- The spin-up uses a 30-year mean seasonal cycle of litter fall, soil temperature and soil moisture to drive soil organic matter dynamics (p. 5). So decomposition depends on soil temperature and moisture, but the functions and parameters are not given.

**5. Time step.** All transformations and fluxes, including respiration (inference: respiration is among "all fluxes"), are computed half-hourly. Vegetation growth and population dynamics are daily (p. 4 and Fig. 1, p. 4).

**6. Page references.**
- Model description: pp. 3-5
- Time step: p. 4
- rm parameter: p. 9

**7. Dryland notes.** The document gives no usable temperature or moisture function for Ra or Rh. Fact: the model runs at a half-hourly time step. Inference: sub-daily wetting could in principle be resolved, but the moisture response is undocumented here (Text S1 or ORCHIDEE documentation would be needed).


## Ecosystem respiration formulations: JSBACH, JULES-ES, ORCHIDEE, ISBA-CTRIP, CABLE-POP

All page numbers are PDF page numbers, which are not always the printed page numbers. Key equations were checked against page images rendered from the PDFs. "Inference" marks anything that is not stated in the document.


### JSBACH (MPI-ESM land component)

**1. Model, version, sources.** JSBACH 3.2 (Reick et al. 2021, MPI documentation): `JSBACH3.2_Documentation_Reick2021_MPI`. JSBACH4 (Schneck et al. 2022, GMD) was checked for respiration content: `JSBACH4_Schneck2022_GMD`.

**2. Reco structure.**
- Ra = Rm + Rg. This is the BETHY "simplified NPP scheme": canopy dark respiration is scaled up to whole-plant maintenance respiration. Stem and root maintenance are not computed separately (p102).
- Rh comes from one of two soil carbon submodels, selected by the namelist switch `with_yasso` (p100, p116):
  - **Yasso07**, extended. It has 18 pools: 9 non-woody and 9 woody. Each set has 4 above-ground litter pools (acid-hydrolysable A, water-soluble W, ethanol-soluble E, non-soluble N), the same 4 below ground, and 1 humus pool (p107-108).
  - **CBALANCE.** It has 5 pools: green litter above and below ground, wood litter above and below ground, and a slow pool (p112).
- The total heterotrophic flux to the atmosphere, F_BA, also includes herbivore respiration (1 − f_faeces)·F_grazing and respired crop harvest F_CH→A (Eq. 6.35, p111; Eq. 6.46, p114).
- NEE is formed as F_L⇔A(t) = F_BA(d−1) − NPP_pot(t) − [NPP_pot(d−1) − NPP_act(d−1)] (Eq. 6.48, p116).

**3. Ra equations.**
- Leaf dark respiration per leaf area, C3 (Farquhar model):
  - A = min(J_C, J_E) − r_d (Eq. 5.26, p86).
  - r_d,0 = γ_d × V_max,0 at 25 °C, with γ_d = 0.011 for C3 (Eq. 5.31; Table 5.2, p87).
  - C4 (Collatz model): r_d,0 = γ_d × V_p,max,0, with γ_d = 0.031 (Eq. 5.58; Table 5.4, p93).
- Temperature and light response (Eq. 5.37, p89):
  - r_d = f(T) × g(I) × r_d,0 × exp[(T/298 K − 1) × E_R/(R·T)]
  - E_R = 45 000 J mol⁻¹ (Table 5.3, p88). R is the gas constant. T is the canopy temperature in K; the input table on p96 lists canopy temperature T_C.
  - High-temperature inhibition: f(T) = 1/(1 + e^{1.3(T − 328 K)}). It drops sharply from 1 to 0 around 55 °C (Eq. 5.35, p88).
  - Light inhibition: g(I) = 0.5 × (1 + e^{−I/(10 µmol m⁻² s⁻¹)}). Above about 50 µmol photons m⁻² s⁻¹, r_d falls to 50 % (Eq. 5.38, p89).
- Nitrogen and canopy scaling:
  - r_d follows V_max, and V_max decreases with cumulative LAI l as V_max(l) = V_max × e^{−k_noon·l} (Eq. 5.39, p89).
  - V_max,0 is PFT-specific (lctlib file).
- Soil moisture does not modify r_d directly. Water stress acts through the stressed stomatal conductance, and r_d enters the stressed J_C and J_E solutions (Eqs. 5.51-5.52, p92). A separate moisture factor on r_d is not documented.
- Canopy scaling:
  - R_d = Λ × r_d, where Λ is LAI, summed over canopy layers (Eq. 6.3, p102).
  - R_m = R_d / f_leaf (Eq. 6.4, p102). f_leaf is "fraction of leaf respiration on total maintenance respiration", hard-coded as `f_aut_leaf`. **Its value is not documented** (Table 6.4, p117).
- Growth respiration:
  - R_g = (CC − 1) × NPP for NPP > 0, otherwise 0 (Eq. 6.5, p102).
  - Hence NPP = (GPP − R_m) / CC when GPP > R_m, and NPP = GPP − R_m otherwise (Eq. 6.6).
  - CC is the construction cost per unit of allocated carbon, hard-coded as `cCost`. **Its value is not documented** (p117).
- JSBACH4: Schneck et al. (2022) only state that "autotrophic respiration is calculated as a prescribed fraction of GPP instead of carbon allocated in the different plant tissues" (p7). They give no equations, and no Rh equations either.

**4. Rh equations.**

*Yasso (JSBACH3.2 option)*
- Litter pools, i ∈ {a, w, e, n} (Eq. 6.29, p110):
  - k_i = α_i × k_clim × h_s(d)
  - Pool dynamics: dC/dt = η_Nlim·A·K·C + b (Eqs. 6.21-6.22, p108).
  - A is the 4×4 mass-flow matrix: −1 on the diagonal, transfer fractions A_i→j ∈ [0, 1] off the diagonal (Eq. 6.32, p110).
  - η_Nlim ∈ [0, 1] is a nitrogen-limitation factor (eq. 7.22).
- Humus pool: k_h = α_h × k_clim (Eq. 6.34, p111). Humus receives a fraction µ_h of the litter decomposition fluxes (Eq. 6.33).
- **Climate function, verified on the page image** (Eq. 6.30, p110):
  - k_clim = exp(β1·T_air + β2·T_air²) × (1 − exp(γ·P))
  - T_air is air temperature and P is the precipitation rate. Both are "taken as average over several weeks to mimic the observational input data used to calibrate Yasso". The exact averaging window is not documented.
  - β1 (K⁻¹), β2 (K⁻²) and γ (m² kg⁻¹) are hard-coded as `temp_p1`, `temp_p2` and `precip_p1` (Table 6.4, p118). **Their numerical values are not documented.** The document refers to Tuomi et al. [139] for "suitable parameter values" (p116).
  - Inference: (1 − e^{γP}) rises with P only if γ < 0. The document does not give the sign.
  - Footnote 19 (p110): air temperature and precipitation are used instead of soil temperature and moisture to stay consistent with the Yasso calibration. "Attempts to replace it by soil moisture were not convincing."
- Woody litter size factor: h_s(d) = min[(1 + Φ1·d + Φ2·d²)^r, 1] for woody pools, and h_s = 1 for non-woody pools (Eq. 6.31, p110).
  - Φ1 (cm⁻¹), Φ2 (cm⁻²) and r are hard-coded and their values are not documented.
  - d is `WoodLitterSize` = 4 cm for all land-cover types (lctlib, p227).
- Baseline rates α_i (yr⁻¹; `ref_decomp_rate_*`): **values not documented.** In the code they are stored as negative numbers (footnote 18, p110).
- Heterotrophic CO2 from Yasso: F_BA = … + k_h·C_h − η_Nlim·Σ(A_i→j + µ_h·δ_ij)(D_i⊥ + D_i⊤) (Eq. 6.35, p111).
- Moisture variable: precipitation rate only. There is no soil moisture term and no wet-end decline.
- Dry end: k_clim → 0 as P → 0, so there is no floor. Inference from the functional form, assuming γ < 0.

*CBALANCE (alternative JSBACH3.2 option)*
- Green litter, above and below ground, verified on the page image (Eq. 6.39, p112):
  - r_LG = ŵ^κ × Q10^{(T_soil − T_ref)/T10} / τ_LG
  - T_ref = 0 °C and T10 = 10 °C. Q10 is hard-coded as `Q10`; its value is not documented in the text.
  - κ = 1 in the standard setup (p113).
  - T_soil is "taken as the temperature of the third soil layer", which gives a time-averaged temperature (footnote 22, p112).
  - τ_LG (`Tau_Cpool_litter_leaf`, lctlib, p225) ranges from 590 to 900 days. Examples: tropical evergreen 870, tropical deciduous 590, extratropical evergreen 900, extratropical deciduous 750, most other types 660 or 820.
- Moisture function, verified on the page image (Eq. 6.40, p113):
  - ŵ = max(w_min, (w_rel − w_c)/(1 − w_c))
  - w_rel = W/W_max is the relative water content of the root zone (Eq. 2.41, p21).
  - w_c = 0.35 ("usually") and w_min = 0.1 ("usually").
  - "This formulation guaranties that the respiration rate does not drop to zero, i.e. that even in very dry regions green litter is decomposed at a minimum rate."
  - The function rises linearly up to 1 at saturation. There is no wet-end decline.
- Wood litter: r_LW = Q10^{T_soil/10 °C} / τ_LW (Eq. 6.43, p113).
  - No moisture dependence: "termites like it really dry!"
  - τ_LW = 10 950 days for all types (lctlib, p225).
- Slow pool: r_S = ŵ^κ × Q10^{T_soil/10 °C} / τ_S, with τ_S "of the order of 100 years" (Eq. 6.45, p113).
- Respired fraction: green litter decomposition goes to the atmosphere at f_LG→A (`Frac_C_litter_green2atmos`). This is 0.85 for trees and 0.5 for grasses, pastures and crops (lctlib, p225). The rest goes to the slow pool (Eq. 6.44).
- Nitrogen: litter fluxes are scaled by η_Nlim (Eqs. 6.37-6.42).

**5. Time step.**
- Photosynthesis and r_d are computed at the sub-diurnal model time step.
- NPP, soil temperature, soil humidity and LAI are averaged daily. Carbon pools, including Yasso and CBALANCE, are updated once a day using the previous day's averages (p103 fn 7; p116).

**6. Page references.**
- Eqs. 5.26-5.38: p86-89. Eq. 5.58: p93.
- Eqs. 6.1-6.6: p102.
- Yasso Eqs. 6.21-6.35: p108-111.
- CBALANCE Eqs. 6.36-6.46: p112-114.
- Parameter table 6.4: p117-118. lctlib values: p225, p227.

**7. Dryland notes.**
- Fact: Yasso's moisture control is a saturating function of several-week mean precipitation, not soil water. Decomposition follows rainfall totals, not the wetting state of the soil.
- Fact: CBALANCE has an explicit dry-end floor (ŵ ≥ 0.1) and a threshold at w_rel = 0.35. Its temperature comes from soil layer 3, which damps diurnal and rewetting-scale signals.
- Inference: neither option represents rewetting pulses or a wet-end reduction.
- Inference: the Yasso β, γ and α values must be taken from Tuomi et al., because this document does not give them.


### JULES-ES (UKESM1 land component)

**1. Model, version, sources.**
- JULES 2.2 carbon and vegetation (Clark et al. 2011, Part 2): `JULES_Part2_Clark2011_GMD`.
- JULES 2.2 energy and water (Best et al. 2011, Part 1): `JULES_Part1_Best2011_GMD`. Used for the soil moisture definitions.
- JULES vn5.1 JULES-CN and JULES-CNlayer (Wiltshire et al. 2021): `JULES-ES_Wiltshire2021_GMD`. Wiltshire et al. describe the N-cycle configuration used in JULES-ES/UKESM1 (p1-2, p21). The configuration they call "JULES-ES … used in UKESM1" has bulk (non-layered) soil biogeochemistry (p21).

**2. Reco structure.**
- R_p = R_pm + R_pg. Maintenance covers leaf, root and stem (Eq. 40, Clark p9).
- Rh = (1 − β_R) × R_tot. R_tot is the summed turnover of 4 RothC pools: DPM, RPM, BIO and HUM (Wiltshire Eqs. 28-29, p8).
- In JULES-CN, an additional "excess C" term Ψ (C that cannot be used because of N limitation) is treated as extra plant respiration (Wiltshire Eqs. 12, 18-21, p7-8).

**3. Ra equations.**
- Leaf dark respiration: R_d = f_dr × V_cmax (Clark Eq. 13, p4).
  - f_dr = 0.015 for broadleaf trees, needleleaf trees, C3 grass and shrubs, and 0.025 for C4 grass (Table 2, p5).
- V_cmax temperature response (Clark Eqs. 4-5, p4):
  - V_cmax = V_cmax25 × f_T(T_c) / {[1 + e^{0.3(T_c − T_upp)}] × [1 + e^{0.3(T_low − T_c)}]}
  - f_T(T_c) = Q10_leaf^{0.1(T_c − 25)}, with Q10_leaf = 2.
  - T_c is the canopy (leaf) temperature in °C.
  - T_low/T_upp (°C): broadleaf 0/36, needleleaf −10/26, C3 grass 0/36, C4 grass 13/45, shrub 0/36 (Table 2, p5).
  - V_cmax25 = n_e × n_l. n_e = 0.0008 (C3) or 0.0004 (C4) mol CO2 m⁻² s⁻¹ kg C (kg N)⁻¹ (Eq. 6).
  - n_0 (top-leaf N) = 0.046, 0.033, 0.073, 0.060 and 0.060 kg N (kg C)⁻¹ for broadleaf, needleleaf, C3, C4 and shrub (Table 2).
  - Inference: R_d therefore has the same temperature response as V_cmax: Q10 = 2 with high- and low-temperature inhibition.
- Canopy scaling options include multi-layer N profiles and light inhibition of leaf respiration (Clark Sect. 3.2, p5-8). JULES-CN uses CanRadMod 5 with k_n = 0.78 (Wiltshire p6).
- Moisture stress factor (Clark Eq. 16, p4; Best Eq. 12, p6):
  - β = 1 for θ > θ_c; (θ − θ_w)/(θ_c − θ_w) for θ_w < θ ≤ θ_c; 0 for θ ≤ θ_w.
  - θ is the mean soil moisture concentration in the root zone.
  - θ_c is defined at a matric potential of −33 kPa (Best p6). The wilting-point potential is not stated in these documents.
- Maintenance respiration, verified on the page image (Clark Eq. 42, p9):
  - R_pm = 0.012 × R_dc × [β + (N_r + N_s)/N_l]
  - R_dc is the canopy dark respiration (mol CO2 m⁻² s⁻¹), and 0.012 converts to kg C m⁻² s⁻¹.
  - Leaf maintenance is β·R_dc, so it is moisture-modified. Root and stem maintenance are "independent of soil moisture, but … have the same dependences on nitrogen content and temperature" (p9).
  - N_l = n_m·σ_l·L, N_r = µ_rl·n_m·R, N_s = µ_sl·n_m·S (Eqs. 43-45, p10).
  - µ_rl = 1.0 for all PFTs. µ_sl = 0.1 for woody PFTs and 1.0 for grasses.
  - S = η_sl·h·L (Eq. 46).
- Growth respiration: R_pg = r_g × (Π_G − R_pm), with r_g = 0.25 for all PFTs (Eq. 41, p9; Table 2).
- GPP: Π_G = A_c + β·R_dc (Eq. 38).

**4. Rh equations.**
- Pool turnover, verified on the page image (Clark Eq. 64, p13; Wiltshire Eq. 36, p9):
  - R_i = κ_si × C_i × F_T(T_soil) × F_s(s) × F_v(v)
  - κ_s (s⁻¹) by pool (Table 8, p13): DPM 3.22 × 10⁻⁷, RPM 9.65 × 10⁻⁹, BIO 2.12 × 10⁻⁸, HUM 6.43 × 10⁻¹⁰.
- **Temperature, option 1: Q10** (Eq. 65, p13):
  - F_T = Q10_soil^{(T_soil − 298.15)/10}, with Q10_soil = 2.0 by default and T_soil in K.
- **Temperature, option 2: RothC** (Eq. 66, p13):
  - F_T = 47.9 / (1 + e^{106/(T_soil − 254.85)})
  - Inference: T_soil is in K, by consistency with Eq. 65. Computed values are about 0.15 at 0 °C, 1.1 at 10 °C and 3.8 at 25 °C.
  - Inference: the expression is singular at 254.85 K (−18.3 °C). Behaviour below that is not documented.
  - Fig. 2 (p13) shows that RothC is steeper than Q10 = 2 below about 35 °C and shallower above it.
- Temperature layer for both options: "the top soil layer (typically 10 cm deep)" (p13). The default layer thicknesses are 0.1, 0.25, 0.65 and 2.0 m (Best p14).
- Which temperature option UKESM1/JULES-ES uses is **not stated** in these documents.
- **Moisture function**, verified on the page image (Clark Eq. 67, p14):
  - F_s = 1 − 0.8(s − s_o) for s > s_o
  - F_s = 0.2 + 0.8 × (s − s_min)/(s_o − s_min) for s_min < s ≤ s_o
  - F_s = 0.2 for s ≤ s_min
  - s is the unfrozen soil moisture content of the top soil layer as a fraction of saturation. s_w is s at wilting point.
  - s_o = 0.5(1 + s_w) and s_min = 1.7·s_w. The original Cox (2001) form used s_min = s_w; this was changed "to simulate a greater sensitivity of respiration reduction in dry soils".
  - Dry end: a floor of 0.2, reached at 1.7 × wilting point, so the rate does not go to zero.
  - Optimum at s_o, halfway between wilting point and saturation.
  - Wet end: decline. Inference: at s = 1, F_s = 0.6 + 0.4·s_w.
  - The Cox form was kept "in preference to the RothC moisture function because of its ability to simulate reduced respiration in very wet soils".
- **Vegetation cover:** F_v = 0.6 + 0.4(1 − v). This is 0.6 under full vegetation and 1 for bare soil (Eq. 68, p14).
- **Respired fraction:** rh = (1 − β_R) × R_tot, with β_R = 1/[4.09 + 2.67·e^{−0.079·clay}] and clay in % (Wiltshire Eqs. 29-30, p8).
  - The text says β_R "ranges from 0.25 for a soil with no clay content to 0.15 for a clay soil".
  - Inference: evaluating the equation gives the reverse, about 0.148 at 0 % clay and 0.244 at 100 % clay. Either the text or the equation is inconsistent.
  - The non-respired fraction goes 46 % to BIO and 54 % to HUM (Eqs. 26-27; Clark Eqs. 72-73).
- **Litter split:** f_dpm = α_dr/(1 + α_dr), with α_dr = 0.25 for trees, 0.33 for shrubs, 0.67 for natural grass and 1.44 for crops (Clark Eq. 69, p14).
- **N limitation (JULES-CN):** DPM and RPM turnover is multiplied by F_N = [(M_BIO + M_HUM − I_BIO − I_HUM)·Δt + N_in] / [(D_DPM + D_RPM)·Δt], limited to the range 0-1 (Wiltshire Eqs. 39-40, p9). BIO and HUM are not N-limited.
- **Layered option (JULES-CNlayer):** R_p,pot(z) = k_p·C_p(z)·F_T(T_soil(z))·F_θ(θ(z))·F_v(v)·exp(−ξ_resp·z), with ξ_resp = 0.8 m⁻¹ (Wiltshire Eq. 44, p10; Table 2, p13).
- **Frozen soil:** the moisture function uses unfrozen water (Clark p14). In layered mode, N_in in a frozen layer is set to zero for F_N (Wiltshire p10).

**5. Time step.**
- Physiology (photosynthesis and plant respiration) runs every model time step, typically 30-60 min (Clark p3; Wiltshire p3: 0.5-1 h).
- TRIFFID vegetation dynamics are updated every 10 days (Wiltshire p3, p12).
- The time step of the soil respiration calculation is not stated explicitly. Wiltshire Eq. 40 refers to "the time step" Δt.

**6. Page references.**
- Clark 2011: Eqs. 4-16 p4; Table 2 p5; Eqs. 38-42 p9; Eqs. 43-46 p10; Eqs. 62-66 and Table 8 p13; Eqs. 67-73 p14.
- Best 2011: Eq. 12 p6; soil layers p14.
- Wiltshire 2021: Eqs. 6-7 p5; Eqs. 24-30 p8; Eqs. 36-40 p9; Eq. 44 p10; Table 2 p13.

**7. Dryland notes.**
- Fact: the moisture function uses top-layer (0.1 m) unfrozen water as a fraction of saturation. It has a fixed floor of 0.2 below 1.7·s_w, and its optimum is at (1 + s_w)/2.
- Fact: the bare-soil multiplier F_v raises Rh by up to 1/0.6 ≈ 1.67× relative to full cover. Inference: this matters for sparse dryland canopies.
- Inference: the 0.1 m layer makes Rh responsive to small rain events, but there is no explicit pulse or rewetting term.
- Fact: leaf maintenance respiration scales with β; root and stem maintenance do not.


### ORCHIDEE

**1. Model, version, sources.**
- ORCHIDEE as described by Krinner et al. (2005, GBC; SECHIBA + STOMATE + LPJ): `ORCHIDEE_Krinner2005_GBC`.
- ORCHIDEE trunk r4999 (Vuichard et al. 2019, GMD): `ORCHIDEEv3_Vuichard2019_GMD`. This paper evaluates GPP. It states that carbon processes come "from Krinner et al. (2005)" and that SOM decomposition "follows the scheme of Parton et al. (1993)" with C/N-independent carbon decomposition rates (p3). **It gives no respiration equations.**
- The SURFEX v8.1 documentation (ISBA-CTRIP sources) adds one ORCHIDEE-relevant fact, used below.

**2. Reco structure.**
- Ra = Σ R_m,i + R_g over leaves, fine roots, sapwood above and below ground, the carbohydrate reserve and "fruits" (Krinner Sect. A6, p28).
- Rh comes from a CENTURY-type scheme (Parton et al. 1988):
  - 4 litter pools: metabolic and structural, above and below ground.
  - 3 SOM pools: active, slow and passive.
  - Each set is kept separately for natural and agricultural land, giving 8 litter and 6 soil pools (p29).

**3. Ra equations**, verified on the page image (p28).
- Non-leaf tissues: R_m,i = c(T) × B_i (Eq. A42). c is in gC (gC day)⁻¹ and B_i is the compartment biomass.
- Leaves: R_m,leaf = c(T) × B_leaf × [0.3λ + 1.4(1 − e^{−λ/2})]/λ, where λ is LAI (Eq. A43).
- Maintenance coefficient: c(T) = max(c_0,i,j × (1 + T/T_0), 0) (Eq. A44).
  - It increases linearly with temperature (p7).
  - c_0 and T_0 are "prescribed for each plant part i and PFT j". **Their values are not documented** in Krinner et al. 2005.
  - For C3 grasses, the slope of the temperature dependence is a function of a local reference temperature T_ref, which acts as acclimation (p7-8).
- Temperatures:
  - Above-ground compartments use 2 m air temperature.
  - Below-ground compartments (fine roots, below-ground sapwood, reserve) use a root-zone temperature, weighted as in Eq. A18 using the root profile (p28).
- There is no moisture factor on maintenance respiration (not documented).
- Cap on maintenance from new assimilate: at most f = 80 % of the time step's allocatable biomass B_a is used for maintenance. Any excess is taken from tissues. B′_a = max(B_a − R_m, (1 − f)·B_a) (Eq. A45).
- Growth respiration: R_g = g × B′_a, with g = 28 % (Eq. A46, p29).

**4. Rh equations**, verified on the page image (p29).
- Metabolic litter: decomposed fraction per step f = c_T × c_H × Δt/τ (Eq. A49).
- Structural litter: f = c_T × c_H × e^{−3l} × Δt/τ, where l is the prognostic lignin fraction (Eq. A52).
- SOM pools: the same equation A49, with a prescribed τ per pool and the same c_T and c_H (p29).
  - The τ values are not tabulated in Krinner 2005. SURFEX Table 4.14 lists the "STOMATE" residence times 1/K_i (yr), used by ISBA-CC (SURFEX p220):
    - Structural litter 0.245 above and below ground; metabolic litter 0.066 above and below ground.
    - Active 0.149, slow 5.37, passive 241.
- Respired fractions are "prescribed following Parton et al. [1988]". Their values are not given in Krinner (p29).
- Litter quality split: f_m = 0.85 − 0.018 × (L/C)(C/N) (Eq. A48).
- **Temperature function:** c_T = 2^{(T − 30 °C)/10 °C} (Eq. A50).
  - This is Q10 = 2 referenced to 30 °C, and the text states 0 ≤ c_T ≤ 1.
  - Inference: this implies c_T is capped at 1 above 30 °C. The cap is not written in the equation.
- **Moisture function as printed:** c_H = min(0, max(1, a·H² + b·H + c)), with a = −1.1, b = 2.4 and c = −0.29 (Eq. A51).
  - Inference: the printed min and max are swapped, because as written c_H ≤ 0. The text says 0 ≤ c_H ≤ 1, so the intended form is c_H = max(0, min(1, −1.1H² + 2.4H − 0.29)).
  - With that reading (computed): c_H = 0 for H ≤ 0.128, rising to 1 near H ≈ 1.
  - The text states that it slows decomposition "in dry (or too wet) soil". However, the printed coefficients give no wet-end decline within 0-1.
- **Moisture variable:** H is relative soil humidity, depth-weighted as in Eq. A18 with a decomposer depth constant ζ = 0.2 m (p27). The same weighting is used for the temperature T.
  - Eq. A18 (p26): A_H = max(0.1, Σ H_i e^{−z_i/ζ} Δ_i / Σ e^{−z_i/ζ} Δ_i).
  - H_i is the "relative soil humidity" of layer i. Its normalisation (for example, between wilting point and field capacity) is not defined in Krinner.
  - Inference: it is not stated whether the 0.1 floor in A18 also applies when the equation is reused for decomposer humidity.
- **Code floor (from SURFEX v8.1, p220):** "while the minimum value of M_d is 0 in (Krinner et al. 2005), the value actually used in the ORCHIDEE code is 0.25."
  - In SURFEX notation the normalised moisture is θ = (w − w_wilt)/(w_fc − w_wilt), clipped to 0-1 (Eq. 4.513).
  - SURFEX Fig. 4.26 (p221) shows the STOMATE curve flat at 0.25 at low moisture and reaching 1 at field capacity.
  - Computed: the floor applies for θ ≤ 0.255.
- No N, O2 or frozen-soil modifier on decomposition is documented in Krinner. Vuichard notes C/N-independent carbon decomposition rates (p3).

**5. Time step.**
- SECHIBA hydrology runs at about 30 min (p2, p8).
- STOMATE handles "processes that can be described with a time step of 1 day", including respiration and decomposition (p2). Krinner p25 gives this as "one or a few days".

**6. Page references.**
- Main-text respiration description: p7-8.
- Eq. A18: p26.
- Eqs. A42-A45: p28.
- Eqs. A46-A52: p29.
- Vuichard 2019: p3.
- SURFEX code-floor note: SURFEX p220-221.

**7. Dryland notes.**
- Fact: the published c_H gives zero decomposition below about 13 % of the normalised moisture range. Per the SURFEX documentation, the ORCHIDEE code instead floors it at 0.25.
- Fact: moisture and temperature are exponentially depth-weighted with ζ = 0.2 m, so the surface layers dominate.
- Fact: c_T is referenced to 30 °C. Inference: this gives low values at moderate temperatures (c_T = 0.25 at 10 °C).
- Inference: there is no explicit wet-end decline or rewetting pulse.


### ISBA-CTRIP (CNRM-ESM2 land component)

**1. Model, version, sources.**
- SURFEX v8.1 Scientific Documentation (Le Moigne et al. 2018), ISBA-A-gs and ISBA-CC: `ISBA-CTRIP_SURFEX_SciDoc_v8.1_LeMoigne2018`.
- ISBA_bgc6 as in CNRM-ESM2-1 (Delire et al. 2020, JAMES): `ISBA-CTRIP_Carbon_Delire2020_JAMES`.

**2. Reco structure.** There are two documented options.
- **(a) ISBA-A-gs, no soil carbon model.** A single ecosystem respiration term, RECO (SURFEX Eq. 4.483, p205).
- **(b) ISBA-CC / ISBA_bgc.**
  - Ra = leaf R_d (which includes leaf growth and maintenance) + structural-biomass maintenance terms (SURFEX p213).
  - In bgc6, sapwood and twig/fine-root respiration are added (Delire p6).
  - Rh comes from a CENTURY/STOMATE scheme: 4 litter pools (structural and metabolic, above and below ground) and 3 SOM pools (active, slow, passive) (SURFEX p216-219).
  - In SURFEX v8.1 ISBA-CC, the wood reservoirs have no respiration (p213).

**3. Ra equations.**
- Leaf dark respiration, ISBA-A-gs: R_d = A_m/9 (SURFEX Eq. 4.432, p196).
  - A_m is the light-saturated net assimilation.
  - A_m,max(T_s) = A_m,max(25) × Q10^{(T_s − 25)/10} / {[1 + e^{0.3(T1 − T_s)}] × [1 + e^{0.3(T_s − T2)}]}, with Q10 = 2.0 and T_s the skin temperature in °C (Eq. 4.425, p194).
  - C3: A_m,max(25) = 2.2 mg m⁻² s⁻¹, T1 = 8 °C, T2 = 38 °C. C4: 1.7, 13 and 38 (Table 4.8, p195).
  - Inference: soil water stress reaches R_d indirectly. Delire p5 says it acts through mesophyll conductance g_m, and hence through A_m.
- bgc5 canopy form: R_leaf = (A_m/9) × LAI (Delire Eq. 7, p5).
- bgc6 replaces this with R_leaf = (A_m/9) × exp(−k_n × LAI), with k_n = 0.2 (Delire Eq. 8, p6).
- Structural biomass, active, ISBA-CC (SURFEX Eq. 4.493, p213):
  - R_Bs,act = Σ B_s,act × η_R × Q10^{(T_s − 25)/10} × dt
  - Q10 = 2 and η_R = 0.01 g g⁻¹ day⁻¹ at 25 °C.
  - T_s is the skin temperature in °C (Eq. 4.477 context, p204).
- Passive and below-ground structural biomass, ISBA-CC, using the Ruimy et al. (1996) linear form (SURFEX Eqs. 4.494-4.495, p213):
  - R_Bs,pas = Σ B_s,pas × R_0 × (1 + 0.16·T_s) × dt
  - R_Bs,bg = Σ B_s,bg × R_0 × (1 + 0.16·T_p) × dt
  - R_0 = 1.19 × 10⁻⁴ g g⁻¹ day⁻¹ at 0 °C. T_s is leaf temperature and T_p is soil temperature, both in °C.
- Sapwood, bgc6, verified on the page image (Delire Eq. 9, p6):
  - R_wood = B_wood × λ_sap × β_wood × f(T)
  - β_wood = 0.0125 "year" at 288 K, as printed. Inference: the unit is presumably yr⁻¹.
  - λ_sap is the sapwood fraction, from sap velocity, maximum transpiration and tree height.
  - f(T) = exp[E_0 × (1/288 − 1/T)], with E_0 = 3500 K (Lloyd and Taylor form; Eq. 10).
  - T is "vegetation temperature, calculated as the weighted average of vegetation and soil surface temperature".
- Twigs and fine roots, bgc6: R_twigs-root = B_twigs-root × β_twigs-roots × f(T), with β_twigs-roots = 1.25 "year" as printed (Eq. 11, p6).
- Growth respiration: in ISBA-CC it is included only within leaf R_d ("R_d corresponds to the sum of the growth respiration and of the maintenance respiration of the leaves", p213). A separate growth fraction for other tissues is **not documented**.
- No moisture factor on maintenance respiration is documented.

**4. Rh equations.**
- **(a) ISBA-A-gs RECO**, verified on the page image (SURFEX Eqs. 4.483-4.484, p205):
  - RECO = RE25 × f(w_g) × Q10^{(T_soil − 25)/10}
  - f(w_g) = min(1, w_g/w_fc)
  - Q10 = 2.0. T_soil is the root-zone soil layer temperature, "at a depth of about 20cm".
  - w_g is surface soil moisture, "corresponding to the first top cm of the soil". w_fc is field capacity.
  - Dry end: linear to zero at w_g = 0, with no floor. No wet-end decline.
  - RE25 is fitted per vegetation type and grid box by assuming multi-year equilibrium: GPP_acc − Harvest_acc = RECO_acc (Eq. 4.485, p206).
- **(b) ISBA-CC decomposition** (SURFEX Eq. 4.510, p219):
  - dC_i/dt = K_ia × M_d × T_d × C_i
  - Rate modifiers (Eq. 4.511): K_1a = K_1·exp(−3·L_s1), K_3a = K_3·exp(−3·L_s3), K_5a = K_5 × [1 − 0.75(f_silt + f_clay)]. The remaining pools use K_ia = K_i.
  - In STOMATE the K_5 texture term uses f_clay only.
  - 1/K_i (yr), STOMATE values used by ISBA-CC (Table 4.14, p220): structural litter 0.245; metabolic litter 0.066; active 0.149; slow 5.37; passive 241.
  - Delire p6: passive turnover is "240 years".
- **Temperature function:** T_d = 2^{(T − 30)/10}, with T in °C (Eq. 4.516, p221).
  - Litter pools use T = T_s (surface temperature). SOM pools use T = T_p (deep soil temperature).
  - Delire p6 describes this as "a Q10 dependency following the formulation of Krinner et al. (2005)".
- **Moisture function, ISBA-CC**, verified on the page image (Eqs. 4.514-4.515, p220):
  - For θ ≤ w_fc: M_d = min(0.05, max(1, −1.1θ² + 2.4θ − 0.29)), as printed.
  - For θ ≥ w_fc: M_d = max(0.5, 1 − 0.5·θ_sat), with θ_sat = (w − w_fc)/(w_sat − w_fc).
  - θ = (w − w_wilt)/(w_fc − w_wilt), clipped to 0-1 (Eq. 4.513).
  - Inference: the printed min and max are reversed. The text and Fig. 4.26 show a minimum of 0.05 at low moisture, a rise to 1 at field capacity, then a linear decline to 0.5 at saturation.
  - Computed: the 0.05 floor applies for θ ≤ 0.152.
  - Inference: the condition "θ ≤ w_fc" mixes the normalised θ with a volumetric w_fc. Fig. 4.26 shows the switch at w = w_fc.
  - The wet-end decline follows Probert et al. (1998, APSIM). The 0.05 floor "is consistent with the group of models described by Paul (2001)" (p220).
- **Moisture layers:** litter pools use surface soil moisture, "a skin soil moisture corresponding to a thin soil layer of about 1cm". SOM pools use root-zone soil moisture (p220-221).
  - Delire Eqs. 18-19 (p11) define DOC leaching "controlled by the same environmental factors as decomposition". They use T_1 and w_1 (soil surface) for above-ground reservoirs and T_2 and w_2 (mean over the first metre) for below-ground reservoirs. That paper refers to Morel et al. (2019) for these functions.
- **Respired fractions:** for structural litter, f_1,CO2 = 0.45(1 − L_1) + 0.3·L_1 above ground and f_3,CO2 = 0.55(1 − L_3) + 0.3·L_3 below ground (Eqs. 4.518-4.519, p222).
- No N limitation: CENTURY nutrient cycles are "not implemented" (p218).

**5. Time step.**
- Photosynthesis and respiration run every 15 min to 1 h, depending on the forcing (Delire p6).
- Respiration terms are accumulated to Δt = 1 day (SURFEX p213). Vegetation carbon pools are updated once a day (Delire p6).

**6. Page references.**
- SURFEX: Eqs. 4.425-4.432 p194-196; Eqs. 4.477 and 4.482-4.485 p204-206; Eqs. 4.492-4.495 p213; Eqs. 4.508-4.511 p218-219; Eqs. 4.512-4.515 and Table 4.14 p220; Eq. 4.516 and Fig. 4.26 p221; Eqs. 4.517-4.519 p221-222.
- Delire 2020: Eqs. 1-8 p4-6; Eqs. 9-11 p6; Eqs. 18-19 p11.

**7. Dryland notes.**
- Fact: litter decomposition is driven by a 1 cm skin soil moisture and the surface temperature. Inference: litter Rh will track rain pulses closely.
- Fact: ISBA-CC has a 0.05 dry-end floor and a wet-end decline to 0.5.
- Fact: the simple RECO option uses min(1, w_g/w_fc) on the top 1 cm, with no floor, and a Q10 = 2 root-zone (about 20 cm) temperature. Inference: this is directly usable as a two-parameter Reco model (RE25, Q10) for tower data.


### CABLE-POP (ACCESS-ESM land component)

**1. Model, version, sources.**
- CABLE-POP (CABLE r4601 era, with CASA-CNP biogeochemistry and POP demography; Haverd et al. 2018, GMD): `CABLE-POP_Haverd2018_GMD`.
- CABLE technical paper (Kowalczyk et al. 2006): `CABLE_TechPaper_Kowalczyk2006`.

**2. Reco structure.**
- Leaf respiration is computed in the biophysics (photosynthesis) code.
- CASA-CNP (daily) "calculates autotrophic respiration". This covers growth and maintenance respiration for leaves, sapwood and fine roots, based on tissue N (Haverd p4; Fig. A1, p21).
- CASA-CNP also handles litter (metabolic, structural, coarse woody debris) and soil (microbial, slow, passive) turnover (Table A1, p26).
- Kowalczyk 2006 uses an older simple carbon pool model. Its soil respiration "is not described in this report" (p11).

**3. Ra equations.**
- Leaf day respiration, Kowalczyk, verified on the page image:
  - C3: R_3d = 0.015 × V_3x, where V_3x is V_cmax at leaf temperature T_f (Eq. 74, p21).
  - C4: R_4d = 0.025 × V_4x (Eq. 78, p22).
  - "respiration by woody tissue and roots is dependent on temperature and the relevant carbon pool size. Details … are given in Wang et al. [2006]" (p22). Not documented here.
- Leaf, Haverd 2018 with acclimation, verified on the page image (p24):
  - R_d,25 = c4 × [c1 + c2·V_cmax,0 + c3·T_WQ] (Eq. A2).
  - c1-c3 are from Atkin et al. (2016, Table S4). **Their values are not given in the document.**
  - c4 = 0.9 (evergreen broadleaf), 1.0 (deciduous broadleaf, evergreen needleleaf, deciduous needleleaf), 0.8 (C3 grass) and 0.7 (other) (p24; Table A1, p25).
  - T_WQ is the mean temperature of the warmest 3 months of the preceding year.
- Instantaneous leaf temperature response, "variable Q10" (Tjoelker et al. 2001; Eq. A3):
  - R_d = R_d,25 × [3.09 − 0.043 × (T + 25.0)/2.0]^{(T − 25.0)/10.0}, with T in °C.
- Light inhibition (Eq. A1, p23):
  - R_l = R_d for I_0 < 10 µmol quanta m⁻² s⁻¹.
  - R_l = [0.5 − 0.05·ln(I_0)] × R_d above that. I_0 is the incoming radiation at the top of the canopy.
- Sapwood and fine roots (Eqs. A4-A5, p24):
  - R_m,sapwood,25 = c5 × N_sapwood × [c1 + c2·V′_cmax,0 + c3·T_WQ]
  - R_m,root,25 = c5 × N_root × [same]
  - c5 = 24 (ENL), 6 (EBL), 12 (DNL), 9 (DBL), and 12 for shrub, C3 grass, C4 grass and tundra (Table A1, p25).
  - V′_cmax,0 uses the maximum leaf N/C and P/C ratios.
  - The instantaneous temperature response is "Lloyd and Taylor (1994)". Its parameters (E_0, T_0) and the temperature used (Fig. A1 mentions "root-weighted soil temperature") are **not given**.
- Growth respiration: mentioned in Fig. A1 ("Evaluate autotrophic growth and maintenance respiration fluxes"). **The equation and fraction are not documented.**
- No moisture factor on Ra is documented.

**4. Rh equations.**
- Base turnover times τ (yr), the same for all PFTs unless noted (Table A1, p26):
  - Metabolic litter 0.01. Fine structural litter 0.20.
  - Coarse woody debris: 1.0 (ENL, DNL, DBL) and 5.0 (EBL, shrub).
  - Microbial soil 0.13 (0.7 tundra). Slow soil 15 (5 tundra). Passive soil 250.
- Lignin fraction of structural C: 0.1 for leaves and roots, 0.4 for wood (Table A1).
- C:N bounds are given for microbial, slow and passive pools (Table A1). N limitation reduces litter and SOM decomposition "when decomposition rate is N-limiting" (Fig. A1, p21).
- Temperature and moisture modifiers: "The soil moisture response of heterotrophic respiration developed by Trudinger et al. (2016) was enabled, and the default Q10 formulation for the temperature response was replaced by that of Lloyd and Taylor (1994)" (p9).
  - **Neither function, nor the default Q10 form, is written out in either document.** The moisture variable, layer, dry-end behaviour and parameters are not documented.
  - Fig. A1 (p21): "Construct root-weighted soil temperature and moisture variables from vertical profiles". Inference: Rh uses root-weighted soil temperature and moisture.
- Soil: 6 vertical layers (p4).
- Rooting depth z_r (m): 1.8 (ENL), 4.0 (EBL), 2.0 (DNL, DBL), 2.5 (shrub), 0.5 (C3 grass), 1.0 (C4 grass), 1.5 (tundra) (Table A1, p25).

**5. Time step.**
- Biophysics, including leaf respiration: 3 h in the Haverd simulations (p9).
- CASA-CNP biogeochemistry (Ra other than leaf, and Rh): daily (p4, p9).
- POP demography: annual.

**6. Page references.**
- Kowalczyk 2006: p11 (printed p6); Eqs. 74 and 78 p21-22 (printed p16-17).
- Haverd 2018: p4; p8-9; Fig. A1 p20-22; Eqs. A1-A5 p23-24; Table A1 p25-26.

**7. Dryland notes.**
- Fact: these two documents do not give the Rh temperature or moisture equations. The Trudinger et al. (2016) and Lloyd and Taylor (1994) sources would be needed.
- Fact: the soil drivers are root-weighted, and grasses have shallow rooting depths (0.5-1.0 m). Inference: Rh responds to a root-zone mean rather than to the surface layer, which damps responses to small rain events.
- Fact: Ra acclimation scales R_d,25 and the sapwood and root base rates with warmest-quarter temperature T_WQ. Inference: whether hot dryland sites get lower base rates depends on the sign of the Atkin c3 coefficient, which is not given here.


## Ecosystem respiration formulations: CLASSIC, GFDL LM4.1, IBIS, DLEM, ISAM, VISIT

Conventions. "p." means PDF page number, not journal page. "Not documented" means the listed documents do not give it. Values I calculated from a printed equation are marked "(my calculation)". Inferences are marked "(inference)".


### CLASSIC (CTEM v2.0 biogeochemistry inside CLASSIC)

**1. Version and sources.** CTEM v. 2.0 as described in Melton & Arora (2016), Appendix A (CLASSIC-CTEMv2_Melton2016_GMD.pdf). CLASSIC v1.0 (Melton et al. 2020, CLASSIC_Melton2020_GMD.pdf) gives no respiration equations. It says CTEM handles maintenance and growth respiration (Arora and Boer 2005a) and heterotrophic respiration (Melton et al. 2015) (p. 4), so the 2016 appendix is the equation source here. The appendix equations were read from page images (p. 22, 25, 26).

**2. Reco structure.**
- Ra = Rm + Rg (A22). Rm = RmL + RmS + RmR (A23): leaf, stem and root maintenance.
- Rh = Rh,D + Rh,H (A30): litter (D) and soil carbon (H). Each PFT has one litter pool and one soil carbon pool, plus separate bare-ground pools.
- NEP = Gcanopy − Rm − Rg − Rh (A38). So Reco = Rm + Rg + Rh (inference from A38).

**3. Ra equations.**
- Leaf maintenance (A24): RmL = ςL × Vm × f25(Q10d,n) × fPAR
  - ςL = 0.015 (C3), 0.025 (C4). Vm is the maximum catalytic capacity of Rubisco (mol CO2 m−2 s−1). fPAR scales from leaf to canopy, "similar to Eq. A15".
  - f25(Q10) = Q10^(0.1 (Tc − 25)), with Tc the canopy temperature (°C) (defined at A4, p. 22).
  - Q10d = 1.3 (day), Q10n = 2.0 (night).
  - In A4, Vm = Vmax × f25(2.0) × Sroot(θ) × 10^−6 / {[1 + exp 0.3(Tc − Thigh)] [1 + exp 0.3(Tlow − Tc)]}. Sroot(θ) is a root-weighted soil-moisture stress term (A5-A7). If the Vm in A24 is this adjusted Vm, leaf respiration also scales with soil-moisture stress and with the high and low temperature limits. The paper does not say whether A24 uses Vmax or the adjusted Vm, and as written f25 would then be applied twice (inference; ambiguity in the document).
- Stem and root maintenance (A25): Rm,i = 2.64 × 10^−6 × ςi × lv,i × Ci × f15(Q10), for i = S, R
  - ςS, ςR: PFT-specific base rates at 15 °C (kg C (kg C)−1 yr−1), Table A2. Values: NDL-EVG 0.090 (0.070) / 0.500; NDL-DCD 0.055 / 0.285; BDL-EVG 0.060 (0.050) / 0.650 (0.400); BDL-DCD-COLD 0.034 / 0.225; BDL-DCD-DRY 0.030 (0.035) / 0.055 (0.150); C3 and C4 crop 0.037 / 0.160; C3 and C4 grass - / 0.100. Values in parentheses are for the version with dynamic competition.
  - Ci: stem or root carbon (kg C m−2). The factor 2.64 × 10^−6 converts kg C m−2 yr−1 to mol CO2 m−2 s−1.
  - Live (sapwood) fraction (A26): lv,i = max(0.05, min[1.0, exp(−0.2835 Ci)]).
  - Q10 depends on temperature (A27): Q10 = 3.22 − 0.046 × (15.0 + T{S,R}) / 1.9, constrained to 1.5-4.0. Stem temperature is air temperature. Root temperature is soil temperature weighted by the root fraction in each layer.
  - The paper defines f25 explicitly but not f15. By analogy, f15(Q10) = Q10^(0.1 (T − 15)) (inference).
  - No direct moisture factor on stem or root respiration.
- Growth respiration (A28): Rg = εg × max[0, (Gcanopy − Rm)], with εg = 0.15. Gcanopy is gross canopy photosynthesis.

**4. Rh equations.**
- (A31) Rh,i = 2.64 × 10^−6 × ςi × Ci × f15(Q10) × f(Ψ)i, for i = D (litter), H (soil C)
  - ςD, ςH: base rates at 15 °C (kg C (kg C)−1 yr−1), Table A3. ςD = 0.4453 (NDL-EVG), 0.5986 (NDL-DCD), 0.6339 (BDL-EVG), 0.7576 (BDL-DCD-COLD), 0.6957 (BDL-DCD-DRY), 0.6000 (crops), 0.5260 (grasses). ςH = 0.0260 (needleleaf), 0.0208 (broadleaf), 0.0350 (crops), 0.0125 (grasses). Bare ground: ςD,bare = 0.5605, ςH,bare = 0.02258.
- Temperature (A32): Q10 = 1.44 + 0.56 tanh[0.075 (46.0 − Ti)], i = D, H. The paper describes this as Q10 ≈ 2.0 below 20 °C and decreasing above 20 °C. Q10 is 1.995 at 10 °C, 1.907 at 30 °C and 1.676 at 40 °C (my calculation).
  - Litter temperature: TD = 0.7 T1 + 0.3 TR (T1 = top soil layer, TR = root temperature).
  - Soil C temperature: mean rooting-zone soil temperature weighted by the root fraction per layer. Soil C is not tracked per layer; it is assumed to follow an exponential profile like roots.
- Moisture: the variable is soil matric potential Ψ (MPa), used as an absolute value. Which layer, or what weighting, gives Ψ is not stated in the 2016 appendix (not documented).
  - Wet range, 0.04 > |Ψ| ≥ |Ψsat| (A33): f(Ψ)H = 1 − 0.5 × [log(0.04) − log|Ψ|] / [log(0.04) − log|Ψsat|]; f(Ψ)D = 1. Soil C respiration falls to 0.5 at saturation. Litter is "continually exposed to air", so it has no wet-end reduction.
  - Optimum, 0.06 ≥ |Ψ| ≥ 0.04 (A34): f(Ψ){D,H} = 1.
  - Dry range, 100.0 ≥ |Ψ| > 0.06 (A35): f(Ψ){D,H} = 1 − 0.8 × [log|Ψ| − log(0.06)] / [log(100) − log(0.06)].
  - Very dry, |Ψ| > 100.0 (A36): f(Ψ){D,H} = 0.2.
  - The dry-end floor is 0.2. Respiration never reaches zero at wilting point or air-dry. f is about 0.65 at |Ψ| = 1.5 MPa, 0.45 at 10 MPa and 0.2 at 100 MPa (my calculation).
- Humification (A37): CD→H = χ × Rh,D. χ is 0.42-0.53 for natural PFTs, 0.10 for crops and 0.45 on bare ground (Table A3). Rh,D is a respiration flux, and an additional χ × Rh,D of litter carbon moves to the soil pool.
- No O2 (other than the wet-end term), frozen-soil or N modifiers. CTEM v2.0 has no N cycle (p. 22). Bare ground uses the same Eqs. A31-A36.

**5. Time step.** Leaf maintenance respiration runs half-hourly with photosynthesis. Stem and root maintenance run daily (p. 24). Rh runs daily (p. 25). CLASS physics uses a 30 min time step offline, and the CTEM biogeochemistry is daily (Melton 2020, p. 2).

**6. Page references (Melton & Arora 2016 PDF).** A4-A7: p. 22. A22-A24: p. 24. A25-A32 and Tables A2-A3: p. 25. A33-A38 and the litter and soil C temperatures: p. 26. Melton 2020: time steps p. 2 and p. 4; US-Wkg semi-arid grassland p. 12; RECO evaluation p. 13.

**7. Dryland notes.**
- Fact: the moisture function has a hard floor of 0.2 at |Ψ| > 100 MPa. It declines only log-linearly between 0.06 and 100 MPa, so Rh stays at 45-65 % of its optimum at matric potentials of 1.5-10 MPa, which are typical of dry surface soil (my calculation).
- Fact: Melton 2020 reports that CLASSIC could not reproduce GPP at the semi-arid Kendall grassland (US-Wkg) during the 2003-2006 drought. It also reports lower RECO variability than flux-tower estimates.
- Inference: the soil C temperature and Ψ are root-zone weighted, not surface-layer, so a pulse that wets only the topsoil would be damped. Neither paper describes a rewetting pulse.


### GFDL LM4.1 (with LM3V and ESM4.1 context)

**1. Version and sources.** LM4.1 as used in ESM4.1 (Shevliakova et al. 2024, GFDL-LM4.1_Shevliakova2024_JAMES.pdf). Dunne et al. 2020 (GFDL-ESM4_LM4.1_Dunne2020_JAMES.pdf) describes the land configuration in ESM4.1. LM3V (Shevliakova et al. 2009, GFDL-LM3V_Shevliakova2009_GBC.pdf) is the predecessor and is covered here for its soil scheme. The leaf respiration equations (A37-A39) and CORPSE Eq. C2 were read from page images (p. 35, p. 41).

**2. Reco structure.**
- LM4.1 has 6 live carbon pools: leaves, fine roots, heartwood, sapwood, seeds and non-structural carbon (Dunne 2020, p. 10).
- Litter is split into leaf and coarse wood and into fast and slow fractions. Each of 20 soil levels holds fast and slow soil C pools plus microbial and microbial-product pools (Dunne 2020, p. 10). Shevliakova 2024 Table 1 lists "fine and coarse litter and root exudates" and soil C "layers consistent with hydrological layers" (p. 3-4).
- The only autotrophic respiration term written in the LM4.1 documents is leaf respiration. Stem, root and growth respiration terms are not documented in these three papers.
- Reco components: Rleaf, documented; other Ra, not documented; Rh = Σ over layers and chemical classes of the respired part of Di, partly documented (see 4).

**3. Ra equations.**
- Leaf respiration: Rleaf = γ × Vm(Tl) (text, p. 36). It appears as the "− γ Vm(Tl)" term in net photosynthesis for C3 (A37) and C4 (A38) (p. 35). GPP = An + Rleaf (p. 36).
  - Tl: leaf temperature (K) of each cohort.
  - γ (leaf respiration factor), Table B1 (p. 40): tropical tree 1.0 × 10^−2; evergreen coniferous 3.0 × 10^−2; temperate tree 3.5 × 10^−2; C4 grass 3 × 10^−2; C3 grass 1.5 × 10^−2.
  - Vm (maximum Rubisco-limited carboxylation rate, mol CO2 m−2 s−1), Table B1: 3.0, 2.1, 2.0, 1.0 and 2.0 × 10^−5 for the same five types.
  - Temperature dependence of Vm (A39): f(T) = exp(E0 × (−1/258.16 − 1/T)), T in K. This is copied exactly as printed on the page image. The double minus sign and the 258.16 reference look like a typesetting error for an Arrhenius form exp[E0(1/Tref − 1/T)] (inference). The text says to see Table B1 for E0, but Table B1 lists no E0 values (not documented).
  - No soil-moisture term in Rleaf is documented. Water stress acts through stomatal conductance (A5, Wolf et al. 2016).
- Stem, root and sapwood maintenance respiration: not documented in Shevliakova 2024, Dunne 2020 or LM3V. LM3V says only that "the NPP formulation is similar to the one in the IBIS model" (LM3V p. 4).
- Growth respiration: not documented.

**4. Rh equations (CORPSE as modified for LM4.1, Appendix C, p. 40-41).**
- (C1) dCi/dt = Ti − Di, where i is the chemical class, Ci is unprotected carbon, Ti is the inputs and transfers, and Di is the decomposition rate. Protected-pool accumulation (Eqs. 6-7 of the Sulman et al. 2014 SI) is disabled.
- (C2), read from the page image:
  Di = max[ 1/τmax , Vmax,i(T) × (θ/θsat)^3 × (1 − θ/θsat)^2.5 × Ci × (M/ΣiCi) / (M/ΣiCi + kM) ]
  - τmax = 500 years: an upper limit on the decomposition time scale. As printed, the first term is 1/τmax, not Ci/τmax, so its units differ from the second term. The intended meaning is presumably a minimum rate of Ci/τmax (inference).
  - Vmax,i(T): the temperature-dependent maximum decomposition rate for class i. Its form and parameters are not given in these documents; they are deferred to Sulman et al. (2014), which is not in the set (not documented).
  - θ, θsat: volumetric soil water content and its saturation value. The variable is relative saturation θ/θsat in each soil layer (inference from the layered structure).
  - M: microbial biomass. kM: half-saturation constant (value not given). ΣiCi: total carbon over classes.
- Moisture function: f(θ) = (θ/θsat)^3 × (1 − θ/θsat)^2.5.
  - It is zero at θ = 0 and at θ = θsat. It peaks at θ/θsat = 3/5.5 ≈ 0.545, where its value is ≈ 0.0226. It is not normalised to 1 in the printed form.
  - Relative to the peak: 0.5 % at θ/θsat = 0.05, 3.4 % at 0.1, 20 % at 0.2 and 49 % at 0.3 (my calculation).
  - So it goes to zero at air-dry, with no floor except the τmax minimum rate. It has a clear optimum and a strong decline when wet: 10 % of the peak at θ/θsat = 0.9 (my calculation). The (1 − θ/θsat)^2.5 term acts as the O2 limitation (inference).
- Carbon use efficiency: the split of Di between microbial growth and CO2 is not documented in the 2024 appendix.
- Frozen soil: "the LM4.1 soil carbon model … was allowed to accumulate soil carbon only in layers that were not frozen" (p. 28). There is no explicit frozen-soil rate modifier. No N cycle in LM4.1 (Dunne 2020, p. 10).
- LM3V predecessor (for reference). There are two soil pools, fast (Cfs) and slow (Css), with decay terms A(Tg, Wr) × kfs × Cfs and A(Tg, Wr) × kss × Css (Eqs. 15-16, LM3V p. 6).
  - A is "a function adopted from ED [Moorcroft et al. 2001; Linn and Doran 1984]" of plant-available soil water (Wr) and soil temperature averaged over 1 m (Tg).
  - The form of A and the values of kfs and kss are not given in the paper; they are in auxiliary figures that are not supplied (not documented).
  - Shevliakova 2024 describes the LM3.0 soil as "one box with an average over multiple soil layer temperatures and soil moisture" (p. 3).

**5. Time step.** Land physics, leaf temperature and photosynthesis run on a 30 min time step (Shevliakova 2024, p. 3 and p. 6). Biomass pools are updated daily. The time step of the CORPSE decomposition calculation is not documented.

**6. Page references.** Shevliakova 2024: Section 2.3 p. 6; Table 1 p. 3-4; A35-A39 p. 35; Rleaf and GPP definition p. 36; Table B1 p. 40; C1-C2 p. 41; frozen layers p. 28. Dunne 2020: pools and 500-yr limit p. 10. LM3V: soil C equations p. 6; NPP like IBIS p. 4.

**7. Dryland notes.**
- Fact: the CORPSE moisture term goes to zero at θ = 0 and is very steep at low saturation, with about 3 % of peak at θ/θsat = 0.1 (my calculation). The only floor is the 500-year minimum turnover.
- Fact: the calculation is layered, so near-surface layers are what respond to rain.
- Inference: because the T and Vmax parameters are not given in these documents, this form cannot be applied to tower or chamber data without Sulman et al. (2014). The documents do not describe rewetting pulses or microbial lags beyond the dynamic M pool.


### IBIS (IBIS-2 / v2.5; code 2.6b4)

**1. Version and sources.** IBIS-2 as described in Kucharik et al. (2000) (IBIS_Kucharik2000_GBC.pdf). The ORNL DAAC guide (IBIS_Guide_ORNLDAAC.pdf) identifies Kucharik 2000 as the documentation of v2.5; it has no equations. IBIS 2.6b4 source code: biogeochem.f and canopy.f. Foley et al. (1996) (IBIS_Foley1996_GBC.pdf, IBIS-1) was read as page images because Kucharik 2000 does not give E0, T0 or γ values.
- canopy.f contains only canopy aerodynamics and energy balance (turcof, turvap and others). It has no plant-respiration code.
- biogeochem.f (subroutine soilbgc) uses the decomposition factors decompl(i) and decomps(i) but does not compute them. They are computed in stats.f (subroutine sumday), which the coordinating reader checked separately; the functions are given below.

**2. Reco structure.**
- Ra = Rleaf + Rstem + Rroot (maintenance) + growth respiration. Growth respiration is a fraction η of (Ag − Rleaf − Rstem − Rroot) (Eq. 9).
- Rh = microbial CO2 from the litter, microbial, slow and passive pools. Soil CO2 flux = fine-root respiration + Rh (Kucharik p. 23).
- Pools:
  - Litter: leaf, root and wood litter, each split into DPM (decomposable), SPM (structural) and RPM (resistant/lignin), so 9 litter pools.
  - Microbial biomass: protected and non-protected.
  - Slow pools: protected (POM) and non-protected (NOM).
  - Passive pool: stabilized OM.

**3. Ra equations.** From page images: Kucharik p. 4-5 and Foley 1996 p. 10.
- Leaf (Eq. 5): Rleaf = γ × Vm. γ is the "leaf respiration cost".
  - Kucharik 2000 gives no γ values. Foley 1996 Table 2 (p. 9): γ = 0.02 (C3 broadleaf), 0.03 (C3 conifer), 0.04 (C4).
  - Vm is cited at 15 °C with an Arrhenius E0 = 3000 (Foley Table 2). Through Vm, Rleaf follows leaf temperature (inference).
- Stem (Eq. 6): Rstem = βstem × λsapwood × Cstem × f(Tstem). Fine root (Eq. 7): Rroot = βroot × Croot × f(Tsoil).
  - β is defined at 15 °C. Kucharik 2000: βstem = 0.0125 yr−1 (sapwood), βroot = 1.25 yr−1. Foley 1996 gives different values: 0.02 yr−1 and 0.20 yr−1.
  - λsapwood: sapwood fraction of stem biomass, estimated from an assumed sap velocity and the previous year's maximum transpiration.
- Temperature (Eq. 8): f(T) = exp[E0 × (1/(15 − T0) − 1/(T − T0))], with T in °C.
  - T is stem temperature for stems and rooting-zone soil temperature for roots.
  - T0 = −273.16 °C, i.e. absolute zero (Foley 1996, p. 10). With that T0 the form is Arrhenius in kelvin, referenced to 15 °C.
  - E0 for stem and root respiration: Foley says "(Table 2)", but Table 2 lists E0 only for τ, Kc, Ko and Vm. Kucharik gives no value. Not documented.
- No moisture factor on maintenance respiration.
- Growth (Eq. 9): NPP = (1 − η) ∫ (Ag − Rleaf − Rstem − Rroot) dt. η = 0.30 in Kucharik 2000 and 0.33 in Foley 1996 (Eq. 17, p. 15).

**4. Rh equations.** From Kucharik 2000 p. 8-9 and biogeochem.f.
- Code form, per day:
  - out_pool = min(decomp × k_pool × C_pool, C_pool).
  - CO2 released = (1 − y) × out_pool, where y is the microbial efficiency.
  - Daily microbial CO2 = (C_begin + C_input − C_end − C_leached) / (86400 × 0.012), giving mol C m−2 s−1 (biogeochem.f lines 1029-1036).
- Which factor applies to which pool, in the code:
  - decompl: leaf and wood litter pools (lm, ls, ll, wm, ws, wl).
  - decomps: root litter pools (rm, rs, rl) and the soil OM transfers (NOM→biomass, POM→biomass, passive→biomass, NOM→passive, POM→passive).
  - Microbial turnover (kbn = 0.045, kbp = 0.005 d−1) is not multiplied by a decomposition factor in the code. Kucharik's text implies the second factor set also applies to microbial turnover, so the paper and the code disagree.
- Base rates (d−1), "defined at 15 °C and 60 % WFPS" (Kucharik Table 2; same values in the code):

  | Pool | Base rate (d−1) | Efficiency y |
  |---|---|---|
  | DPM leaf | 0.15 | 0.40 |
  | DPM root | 0.10 | 0.40 |
  | DPM wood | 0.00 in the table; kwm = 0.001 in the code | 0.40 |
  | SPM leaf | 0.01 | 0.30 |
  | SPM root | 0.005 | 0.30 |
  | SPM wood | 0.001 | 0.30 |
  | RPM leaf | 0.01 | 1.0 (to slow OM) |
  | RPM root | 0.005 | 1.0 (to slow OM) |
  | RPM wood | 0.001 | 1.0 (to slow OM) |
  | Pbio→Pom | 0.005 | 1.0 |
  | Nbio→Nom | 0.045 | 1.0 |
  | Pom→Pbio | 1.0 × 10^−4 | 0.25 |
  | Nom→Nbio | 0.001 | 0.20 |
  | Pom, Nom → Som | 1.0 × 10^−6 | 1.0 |
  | Som (→biomass) | 8.0 × 10^−7 | 0.20 |

  The code comment says the modifying functions are "based on 15 C" and the rates are per day. The code assigns ypb = 0.20 and ynb = 0.25, which is the reverse of Table 2 (0.25 for Pom→Pbio, 0.20 for Nom→Nbio).
- Temperature, from the 2.6b4 source (stats.f, subroutine sumday; added by the coordinating reader, not in the papers): a Lloyd-Taylor form referenced to 15 °C.
  - f(T) = exp[344.0 × (1/(288.16 − 227.13) − 1/(Tsoil − 227.13))], Tsoil in K, capped at 10. Below 237.13 K (−36 °C) Tsoil is held at 237.13 K.
  - So E0 = 344 K and T0 = 227.13 K (−46.02 °C), not the LPJ value of 308.56 K. Implied Q10 (my calculation) is about 2.5 from 10 to 20 °C.
- Moisture, from the same routine: water-filled pore space after Linn and Doran (1984), via Williams et al. (1992) and Friend et al. (1997). This is the same function LPJ-GUESS uses.
  - WFPS (%) = (1 − ice fraction) × wsoi × 100, where wsoi is liquid water as a fraction of pore space not occupied by ice.
  - f(W) = exp[−(WFPS − 60)² / 800] for WFPS < 60.
  - f(W) = 0.000371 WFPS² − 0.0748 WFPS + 4.13 for WFPS ≥ 60.
  - Dry end: about 0.011 at WFPS = 0 (no hard floor). Optimum at 60 % WFPS. Wet end: about 0.36 at saturation.
- Combined factor = max(0.001, min(10, f(T) × f(W))), averaged over each day's time steps.
- Depths:
  - The litter factor (decompl) uses the top soil layer's temperature, moisture and ice.
  - In the code, the soil factor (decomps) uses the thickness-weighted mean of the top two soil layers. Kucharik 2000 says 0-100 cm weighted by root fraction; in the code the root-weighted values are computed but used only for diagnostics.
  - Decomposed carbon is aggregated over the profile, not tracked per layer.
- Other modifiers: lignin partitioning (lig_frac = 0.5) and clay/sand effects (fbpom fixed at 0.50 in the code; leaching depends on sand fraction). N mineralization and immobilization are computed, but no N limitation of decomposition rates appears in the supplied code. Kucharik notes that O2 and CO2 soil profiles are not accounted for (p. 26). No frozen-soil term is documented.

**5. Time step.** Physics and canopy physiology run on a 60 min time step (Kucharik p. 10). Soil decomposition runs daily (p. 8). Annual NPP is integrated over the year (Eq. 9).

**6. Page references.** Kucharik 2000: Eqs. 5-7 p. 4; Eqs. 8-9 p. 5; decomposition description p. 8; Table 2 p. 9; time step p. 10; soil respiration and NEE p. 23; root fraction p. 26. Foley 1996: Table 2 p. 9; Eqs. 8-12 p. 10; Eq. 17 p. 15. Code: biogeochem.f lines 212-255 (rates), 257-282 (efficiencies), 508-598 (fluxes), 1029-1036 (CO2 flux).

**7. Dryland notes.**
- Fact: litter decomposition is driven by 0-10 cm temperature and moisture, so surface litter responds to topsoil wetting. Soil pools use 0-100 cm root-weighted values.
- Fact: Kucharik reports soil CO2 "near zero" in deserts, fine-root respiration at 16-51 % of soil CO2 by biome (average near 0.30), and open shrublands and deserts as net C sources of 13-40 g C m−2 yr−1.
- Fact (code): the WFPS function falls to about 1 % of its optimum in air-dry soil and is non-zero throughout, and the combined factor has a floor of 0.001. Because WFPS is relative to total porosity, coarse dryland soils sit at low WFPS most of the time.


### DLEM

**1. Version and sources.** DLEM as described by Tian et al. (2010), in Chinese with equations (DLEM_Tian2010_ActaGeogSin.pdf). Tian et al. (2015) (DLEM_Tian2015_EHS.pdf) is a CH4 and N2O budget paper. It gives no CO2 respiration equations and confirms a daily time step. Eq. 11 was read from page images (p. 6-7). The −10 °C cutoff is confirmed on the image.

**2. Reco structure.**
- Ra = maintenance (Rm) + growth (Rg) for plant organs: leaves, stems/sapwood, fine roots and coarse roots (2010, p. 4-5).
- Litter: for forests and shrublands, 7 pools (coarse woody debris plus aboveground and belowground very-labile, moderately-labile and resistant pools).
- SOM: very-labile (SOMv), moderately-labile (SOMm), resistant (SOMr) and DOC.
- Rh = CO2 from litter decomposition + CO2 from SOM decomposition (Eqs. 10-12).

**3. Ra equations.**
- Maintenance respiration: only text is given (p. 5): Rm is linked to organ N content following Ryan (1991) and Lloyd & Taylor (1994), "adjusted for temperature and different growing seasons". No equation or parameters are given (not documented).
- Growth respiration: "DLEM assumes 25 % of GPP is used for daily growth respiration" (p. 5). As written this is 0.25 × GPP, not 0.25 × (GPP − Rm).

**4. Rh equations (Eq. 11, p. 6-7; Eq. 12, p. 7).**
- Litter: LITCloss,dec = Σi [klit,i × fi(T) × CLIT,i] × f(W) × f(N).
- SOM: SOMCdecom = Σi [ksom,i × fi(T) × CSOM,i] × f(W) × f(N). A fraction Krh of SOM decomposition goes to CO2. The rest goes to DOC and more stable pools (SOMv→SOMm→SOMr). SOMr goes to DOC or CO2.
- klit,i is the decomposition rate at 25 °C and optimal soil moisture. Base rate values for the pools are not given (not documented).
- Temperature, a Lloyd & Taylor form:
  - fi(T) = 0 for T ≤ −10 °C.
  - fi(T) = exp[308.56 × (1/71.02 − 1/(T + 46.02))] for T > −10 °C, with T in °C.
  - It equals 1 at 25 °C. It is 0.015 at −10 °C (so there is a small step at the cutoff), 0.094 at 0 °C, 0.31 at 10 °C and 1.71 at 35 °C (my calculation).
  - T is daily mean air temperature for aboveground litter pools and daily mean soil temperature for belowground pools.
- Moisture (Eq. 11, as printed):
  - f(W) = 1 for vwc_optmin ≤ vwc ≤ vwc_optmax.
  - f(W) = vwc(vwc − 1) / [vwc(vwc − 1) − (vwc − vwc_optmin)^2], printed condition "for vwc > vec_optmin".
  - f(W) = vwc(vwc − 1) / [vwc(vwc − 1) − (vwc − vwc_optmax)^2], printed condition "for vwc > vec_optmax".
  - vwc_optmin = vwc_wp + (vwc_fc − vwc_wp)/4.
  - The printed condition for the second case must mean vwc < vwc_optmin (inference; typesetting error). vwc_optmax is not defined: the line at the top of p. 7 repeats the vwc_optmin formula (not documented).
  - Variable: vwc, the volumetric water content of the first soil layer, which is 0-50 cm (p. 2 and p. 7). vwc_fc is field capacity and vwc_wp is wilting point.
  - Dry end: f(W) → 0 only at vwc = 0 (air-dry), not at wilting point.
    - With vwc_wp = 0.05 and vwc_fc = 0.15: f = 0.99 at vwc = 0.05 (wilting point), 0.87 at 0.02 and 0.70 at 0.01 (my calculation).
    - With vwc_wp = 0.10 and vwc_fc = 0.30: f = 0.83 at vwc = 0.05 and 0.54 at 0.02 (my calculation).
  - Wet end: f declines above vwc_optmax and reaches 0 only at vwc = 1. Because vwc_optmax is undefined, its size cannot be stated (inference).
- N modifier: f(N) = 0.9 + 0.1 × sqrt(8.5 / CNsom,r), where CNsom,r is the C:N ratio of the resistant SOM pool.
- No frozen-soil term beyond the −10 °C cutoff. CH4 processes are restricted to 0-50 cm.

**5. Time step.** Daily for photosynthesis, plant respiration and decomposition (2010, p. 2). DLEM "runs at a daily time step" (2015).

**6. Page references (2010 PDF).** Model layers and time step p. 2; Rm and Rg text p. 5; Eq. 10 and Eq. 11 (f(T), f(W)) p. 6; vwc_optmin, f(N) and symbol definitions p. 7; Eq. 12 p. 7.

**7. Dryland notes.**
- Fact: moisture is the bulk 0-50 cm vwc. The function stays near 1 down to and below wilting point in coarse soils (my calculation), so it barely limits Rh in dry soils. It reaches zero only at vwc = 0.
- Fact: aboveground litter uses air temperature.
- Inference: this form will not reproduce surface-drying suppression or rewetting pulses unless a shallower vwc is substituted. vwc_optmax must be taken from another source.


### ISAM

**1. Version and sources.** ISAM with dynamic crop growth for corn and soybean (Song et al. 2013, ISAM_Song2013_BG.pdf), Appendix Tables A1-A2. Eqs. A12-A17 were read from the page image (p. 22).

**2. Reco structure.**
- Ra: maintenance respiration of leaf (green + dead), stem, root and grain, plus growth respiration partitioned to the same organs (A12-A17).
- Rh: ISAM has 8 litter and SOM pools (p. 2). The paper says the carbon-cycle equations are documented in El-Masri et al. (2013), which is not in the set. No Rh equations are given (not documented).

**3. Ra equations.**
- (A12) NPPi = GPPi − (Rm_leaf,i + Rm_stem,i + Rm_root,i + Rm_grain,i) − Rg,i. The subscript i is the day.
- (A13) Maintenance:
  - Rm_leaf = kleaf × (Cg_leaf + Cd_leaf)/CNleaf × g(Tleaf)
  - Rm_stem = kstem × Cstem/CNstem × g(Tleaf)
  - Rm_root = kroot × Croot/CNroot × g(Tsoil)
  - Rm_grain = kgrain × Cgrain/CNgrain × g(Tleaf)
  - The text says stem uses stem temperature, but the printed equation uses Tleaf.
- Coefficients at 20 °C (g C g N−1 s−1), corn and soybean the same (Table A1, p. 19): kleaf = 3.37 × 10^−7, kstem = 1.05 × 10^−7, kroot = 3.37 × 10^−7, kgrain = 1.68 × 10^−7.
- C:N ratios (corn, soybean): leaf 32, 12; stem 33, 12; root 48, 50; grain 200, 200.
- (A14) g(Tleaf) = Q10_above^(Tleaf − 293.16); g(Tsoil) = Q10_below^(Tsoil − 293.16), with T in K.
  - This is copied as printed. The exponent has no "/10", which would make the function far steeper than a Q10 law. Presumably (T − 293.16)/10 is intended (inference).
- (A15) Q10_above = 3.22 − 0.046 × (Tleaf − 273.16); Q10_below = 3.22 − 0.046 × (Tsoil − 273.16).
- No moisture factor on maintenance respiration. Leaf dark respiration in the photosynthesis scheme follows Oleson et al. (2008) and depends on Vcmax25 and soil water (p. 2), but its equation is not given.
- (A16) Growth: Rg,i = max(0, 0.25 × (GPPi − ΣRm)).
- (A17) Rg is partitioned to each organ in proportion to its carbon.

**4. Rh equations.** Not documented in Song 2013.

**5. Time step.** The model is driven at hourly or half-hourly time steps (p. 2). Rm, Rg and NPP are written per day (subscript i = day, Table A1).

**6. Page references.** Model description p. 2; respiration text p. 4-5; Table A1 parameters p. 19; Eqs. A12-A17 p. 22.

**7. Dryland notes.**
- Fact: this ISAM paper covers only crop Ra and has no Rh formulation, so it gives nothing directly usable for dryland Rsoil.
- Inference: the Rm form (N-based, with a temperature-dependent Q10 taken from CTEM's stem form) could be used for root respiration, but the printed exponent should be checked against El-Masri et al. (2013).


### VISIT (Sim-CYCLE carbon core)

**1. Version and sources.** VISIT's carbon cycle is Sim-CYCLE (Ito & Oikawa 2002, VISIT_SimCYCLE_Ito2002_EcolModel.pdf). Ito (2012) (VISIT_Ito2012_JHM.pdf) summarizes VISIT and refers to Ito & Oikawa (2002) for details. Eqs. 22-31 and Table 2 were read from page images (p. 8-10, p. 13).

**2. Reco structure.**
- AR = ARM + ARG = Σ over foliage, stem and root of ARMX + Σ of ARGX (Eq. 22): six terms.
- HR = HRL + HRH (Eq. 27): labile litter WSL and humus WSH.
- NPP = GPP − AR. NEP = NPP − HR. So Reco = AR + HR (inference).

**3. Ra equations.**
- (Eq. 23) ARMX = SARMX × exp[(ln(QT)/10) × (TG − 15)] × WPX. This is a Q10 form with reference 15 °C.
  - TG is ground-surface temperature, an NCEP input (p. 4), and is used for all organs.
  - WPX: organ biomass.
- (Eq. 24) QT = 2.0 × exp[−0.009 (TG − 15)]. Table 2 lists QT = 2 for all sites, so it is unclear whether Eq. 24 or a constant was used in the site runs.
- (Eq. 25) Size dependence for stem and root: SARM = φ1 + φ2 / {φ3 + exp[φ4 (WP − φ5)]}. φ1-φ5 values are not given (not documented).
- SARM values (Table 2), listed for TRF, LPF, BLF, WTG-C3 and WTG-C4:
  - SARMF = 1.75, 1.60, 1.01, 2.45, 2.60.
  - SARMC (heart) = 0.1750, 0.1580, 0.0580, 1.3000, 0.7500, with a second row for the forests of 0.0145, 0.0143, 0.0033.
  - SARMR (heart) = 0.5200, 0.5030, 0.0500, 1.0200, 0.9000, with a second row of 0.0420, 0.0423, 0.0082.
  - Units: Table A1 gives SARM as Mg C Mg C−1 day−1. The Fig. 4 example uses "1.0 kg C Mg−1 C per day", so Table 2 values are probably kg C Mg C−1 day−1 (inference). What the two rows mean is not explained; probably sapwood and heartwood (inference).
- No moisture factor on ARM.
- (Eq. 26) Growth: ARGX = SARGX × ΔWPX ≅ SARGX × PTX / (1 + SARGX). It is computed only when ΔWP > 0. PTX is photosynthate translocated to the organ.
  - SARG values: foliage 0.60, 0.45, 0.21, 0.65, 0.55; stem 0.24, 0.23, 0.12, 0.20, 0.25; root 0.31, 0.25, 0.12, 0.20, 0.32.
- (Eq. 33) EP = GPP − ARM = Σ PTX.

**4. Rh equations.**
- (Eq. 28a) HRL = SHRL × WSL × FHRL(TS10) × FHRL(MSUP).
- (Eq. 28b) HRH = SHRH × WSH × FHRH(TS200) × FHRH(MSLW).
- Base rates (Table 2), for TRF, LPF, BLF, WTG: SHRL = 0.50, 0.72, 1.87, 0.87; SHRH = 0.23, 0.30, 1.15, 0.07. Units are given as Mg C Mg C−1 day−1 in Table A1; the Fig. 2d example uses kg C Mg−1 C per day. Same unit ambiguity as SARM (inference: kg C Mg C−1 day−1).
- Temperature (Eq. 29): FHR(TS) = exp[308.56 × (1/56.02 − 1/(TS + 46.02))], with TS in °C.
  - This is Lloyd & Taylor referenced to 10 °C (FHR = 1 at 10 °C). It is 0.30 at 0 °C, 2.30 at 20 °C and 4.26 at 30 °C (my calculation).
  - TS10 (10 cm soil temperature) drives litter; TS200 (200 cm) drives humus.
  - "We do not explicitly include the effect of soil freezing."
- Moisture (Eqs. 30-31): FHR(MS) = min{FHR(WA), FHR(AE)}, with x = MS/WHC.
  - FHR(WA) = WA0 + x / (KMWA + x): microbial water limitation.
  - FHR(AE) = AE0 + (1 − x) / (KMAE + (1 − x)): aeration limitation.
  - Parameters: KMWA = 0.10, 0.08, 0.09, 0.10 (soil parameters, Table 2). KMAE = 0.20, 0.30, 0.10, 0.20 (C3), 0.05 (C4); KMAE is listed among the plant parameters. WA0 and AE0 ("minimum values") are not given (not documented).
  - Variable: soil water relative to water-holding capacity, MS/WHC.
    - Litter uses the upper layer MSUP: 0-30 cm in Sim-CYCLE (Appendix, p. 27). Ito 2012 describes the upper layer as 0-10 cm (p. 3).
    - Humus uses the lower layer MSLW, from the upper layer's base to rooting depth.
  - Dry end: FHR(WA) → WA0 at x = 0, so the floor equals WA0 (value not given).
  - Wet end: FHR(AE) → AE0 at saturation, so there is an optimum and a decline near saturation.
  - The functions are not normalised to 1. For example, FHR(WA) at x = 1 is WA0 + 1/1.10 (my calculation).
- No N modifier.

**5. Time step.** Monthly (Sim-CYCLE abstract, p. 1; Ito 2012, p. 2 and p. 4). Water budget: monthly two-layer bucket.

**6. Page references.** Sim-CYCLE 2002: Eq. 22 p. 8; Eqs. 23-29 p. 9; Eqs. 30-35 p. 10; Table 2 p. 13; Table A1 (SARM, SHR units) p. 24-25; soil layers p. 27; inputs TG, TS10, TS200 p. 4. Ito 2012: model summary and soil layers p. 2-3.

**7. Dryland notes.**
- Fact: HR moisture is the minimum of a Michaelis-type water-limitation term and an aeration term on MS/WHC. The dry-end floor is WA0 (unpublished here). The litter pool responds to the upper-layer bucket.
- Fact: the model runs monthly with a bucket hydrology, so event-scale rewetting pulses are not resolved.
- Inference: to apply this form to chamber or tower data, WA0 and AE0 must be fitted, and the temperature reference (10 °C) differs from DLEM's (25 °C) even though the 308.56 and 46.02 constants are the same.


## Ecosystem respiration in CARDAMOM/DALEC, ED (v3 and 2.2), YIBs, GISS Ent, MATSIRO6, INM-CM5 and HAL

Page numbers are PDF page numbers (page 1 = first page of the PDF), not journal page numbers. "Not documented" means the staged document is silent. Inferences are labelled.

### CARDAMOM / DALEC (five DALEC versions, M1-M5)

**1. Model, version, source.** CARDAMOM model-data fusion framework calibrating five DALEC versions (M1-M5) over Brazil, 1° × 1°, 2001-2017. Source: Smallman et al. (2021), Earth Syst. Dynam. 12, 1191-1237 (CARDAMOM_Smallman2021_ESD.pdf).

**2. Reco structure.** Reco = Ra + Rh. Live pools: labile, foliage, fine root, wood. Dead pools: litter (combined foliage and fine-root litter) and soil in M1-M4; M5 adds a wood litter pool (Fig. 2, p. 4). Rh comes from the litter and soil pools (and wood litter in M5) through "Decomposition" (Fig. 2, p. 4). NEE = Ra + Rhet − GPP; NPP = GPP − Ra (p. 17).

**3. Ra.** No tissue-level maintenance respiration and no temperature function for Ra in any version:
- M1-M3: Ra = (Ra:GPP) × GPP, where Ra:GPP is a calibrated fraction (Table 1, p. 5; Table A1, p. 34).
- M4-M5: Ra = Rm + Rg. Rm = (Rm:GPP) × GPP (calibrated fixed fraction). Rg = 0.22 × C allocated to live tissue, "equivalent to 28 % of NPP" (Waring and Schlesinger 1985) (p. 17; Table 1, p. 5).
- All versions apply a prior Ra:GPP = 0.46 ± 0.12 (Collalti and Prentice 2019), i.e. 1 − CUE (p. 17).
- Ra depends on temperature and moisture only indirectly, through GPP (inference).

**4. Rh.** The paper gives no equations. Its text says "Decomposition of dead organic matter and associated Rhet follows first-order kinetics with an exponential temperature sensitivity" (p. 17). Calibrated parameters (Table A1, p. 34):
- Litter mineralisation (M1-M3): baseline litter turnover to Rhet, d⁻¹ at 0 °C.
- Litter decomposition (M1-M3): d⁻¹ at 0 °C. The table describes it as "Fraction of fine root loss per day", which looks like a copy error in the table (inference).
- Litter turnover (M4-M5) and wood litter turnover (M5): d⁻¹ at 0 °C, applied together with "decomposition efficiency" (the fraction of turnover sent to soil; the rest is presumably respired, inference).
- Soil mineralisation (M1-M5): baseline soil turnover to Rhet, d⁻¹ at 0 °C.
- Rhet coefficient (M1-M5): "exponential temperature response coefficient for Rhet", dimensionless.
- Implied form (inference; not written in the paper): Rh,i = k_i × exp(θ × T) × C_i, with k_i the rate at 0 °C and θ the Rhet coefficient. The temperature variable (air or soil) is not documented. Prior ranges and posterior values of the parameters are not given in this document. The "0.12" for the Rhet coefficient (p. 8; Table A2, p. 35) is a reduction in uncertainty (1 − posterior:prior), not a parameter value.
- **Moisture term on Rh: none documented in any version.** M1 and M2 have no direct effect of soil moisture on C cycling. M3-M5 simulate dynamic soil moisture, but its documented effect is on GPP through ACM2 stomatal conductance (pp. 15, 17). M2 runs ACM2 with soil moisture fixed at saturation (p. 17). No O2, depth, frozen-soil or N modifiers are documented.

**5. Time step.** Monthly (pp. 3-4).

**6. Pages.** Fig. 2 structures p. 4; Table 1 p. 5; Appendix A2 model description p. 17; Table A1 parameters p. 34; Table A2 p. 35; soil-moisture discussion p. 15.

**7. Dryland notes.** Fact: no version has a moisture limitation on Rh, so dry-season Rh in this form follows temperature and substrate only. Fact: the Caatinga (the driest biome) is the only place where the soil-moisture feedback (on GPP) mattered in projections (p. 15). Inference: Rh in this form will be overestimated in hot, dry periods unless moisture effects are absorbed into calibrated turnover rates.

### EDv3 (Ecosystem Demography v3.0)

**1. Model, version, source.** ED v3.0, global 0.5° evaluation. Source: Ma et al. (2022), GMD 15, 1971-1994 (EDv3_Ma2022_GMD.pdf).

**2-5. Respiration.** Not documented in the main paper. The paper states only that ED tracks "carbon decomposition in various pools (metabolic litter pool, structural litter pool, soil slow pool, soil passive pool, wood product pool, harvested crop pool, etc.)" and that carbon dynamics include respiration and "carbon decomposition and respiration in soil carbon pools" (Fig. 2 caption, p. 4). Full submodule descriptions and parameter tables are in the Supplement (p. 2), which was not staged. Leaf physiology was reformulated (Farquhar C3, von Caemmerer C4, Sect. S3). Hydrology now includes Penman-Monteith evaporation and snow (Sect. S9) (pp. 4-5). There are no respiration equations, temperature or moisture functions, or base rates in the staged document. Emergent soil C residence time is about 11.4 years, "close to the lower bound" of CMIP6 ESMs (p. 17). Time step: not documented for respiration. Forcing includes MERRA2 multilayer soil temperature (TSOIL1-3) (p. 5).

**6. Pages.** p. 2 (Supplement holds equations); p. 4 (Fig. 2); p. 17 (soil C residence time).

**7. Dryland notes.** Fact: no respiration formulation can be taken from this document. Inference: if EDv3 keeps the ED2 lineage soil scheme, the ED2.2 section below applies, but the paper does not say so.

### ED2.2 (ED lineage; _extras)

**1. Model, version, source.** ED-2.2. Source: Longo et al. (2019), GMD 12, 4309-4346 (_extras/ED2.2_Longo2019_GMD.pdf). Parameter values are in Supplement Tables S4-S6, which were not staged. **No parameter values for the double-logistic functions are in the main text.**

**2. Reco structure.** CO2 flux into the canopy air space (Eq. 24, p. 14):

Ċc = Ċa,c + Σk Ċl,k + Σk Ċr,k + Σk Ċn,k + Σk ĊΔ,k + Σj Ċe,j

where Ċl,k is net leaf flux (leaf respiration − GPP), Ċr,k is fine-root respiration, Ċn,k is storage turnover respiration, ĊΔ,k is growth and maintenance respiration, and Ċe,j is heterotrophic respiration from three soil/litter pools: e1 fast (metabolic litter and microbial), e2 intermediate (structural debris), e3 slow (humified and passive). Rh is a simplified CENTURY (Bolker et al. 1998) (p. 14).

**3. Ra.**
- Generic temperature function (Eq. 84, p. 22): T(T, x) = x15 × Q10x^((T − T15)/10), with x15 the value at T15 = 288.15 K (15 °C) and Q10x the sensitivity (Table S4).
- Modified function with high and low cut-offs (Eq. 86, p. 22): T′(T, x) = T(T, x) / ({1 + exp[−fCold (T − TCold)]} × {1 + exp[+fHot (T − THot)]}), where fCold, fHot, TCold and THot are PFT parameters (Tables S5-S6, not staged).
- Leaf respiration (Eq. 90, p. 23): R_k = fR × Vcmax,k, where fR is a PFT parameter. Vcmax follows T′ (Eq. 86) (p. 22). Leaf physiology is "controlled exclusively by the leaf environment" (p. 22), so the temperature is leaf temperature (inference from context). No moisture factor is written on leaf respiration.
- Fine-root respiration (Eq. 99, p. 24): Ċr,k = Cr,k × Σj [T′(Tg,j, rr,k) Δzg,j] / Σj Δzg,j, summed over the soil layers j from the cohort's rooting layer to the surface. rr,k (s⁻¹) is root metabolic activity at 15 °C. It uses soil-layer temperature Tg,j, weighted by layer thickness (roots are uniformly distributed in mass with depth). Same T′ form as leaves. No moisture term.
- Storage turnover (Eq. 100, p. 24): Ċn,k = τn,k × Cn,k (constant rate).
- Growth and maintenance (Eq. 101, p. 24): ĊΔ,k = τΔ,k × CΔ,k, where CΔ,k is the carbon accumulated over the previous day (Eq. 25). Rates are PFT parameters (Tables S5-S6). There is no separate growth fraction in the main text.

**4. Rh** (Eqs. 102-105, p. 24; equations read from the page image):
- Ċe,j = Ce,j × fhe,j × Be,j × E_T(T̄g20) × E_ϑ′(ϑ̄′20)
- Be,j is the decay rate at optimal conditions (Bolker et al. 1998; Table S4). fhe,j is the fraction of decay lost as CO2, with fhe,3 = 1. The non-respired fraction of e1 and e2 goes to e3.
- T̄g20 and ϑ̄′20 are the mean soil temperature and mean relative soil moisture of the top 0.2 m.
- Moisture variable: ϑ′g,j = (ϑg,j − ϑRe)/(ϑPo − ϑRe). This is volumetric water content scaled between residual moisture (ϑRe) and porosity (ϑPo).
- Temperature: E_T = 1 / ({1 + exp[−f̂Cold (T̄g20 − TgCold)]} × {1 + exp[+f̂Hot (T̄g20 − TgHot)]}).
- Moisture: E_ϑ′ = 1 / ({1 + exp[−f̂Dry (ϑ̄′20 − ϑ′Dry)]} × {1 + exp[+f̂Wet (ϑ̄′20 − ϑ′Wet)]}).
- Both are double logistics: they reduce decomposition at low and high temperature and in dry and saturated soil. The parameters (f̂Cold, TgCold, f̂Hot, TgHot, f̂Dry, ϑ′Dry, f̂Wet, ϑ′Wet) are in Table S4, not staged.
- Dry end: the function is logistic, so it approaches but never reaches zero at ϑ′ = 0 (residual water content). How close to zero it gets depends on f̂Dry and ϑ′Dry (inference from the functional form). There is an optimum plateau and a decline toward saturation.
- E_T has no Q10 form; it is a pure logistic window. No O2, depth, frozen-soil or N modifiers are written in the main text.

**5. Time step.** Respiration fluxes (autotrophic and heterotrophic) are computed at the biophysics step, Δt_Bio = 2-15 min. Soil litter pools and the plant carbon balance are updated daily (Table 2, p. 7).

**6. Pages.** p. 7 (Table 2); p. 14 (Eqs. 24-25, pool structure); p. 22 (Eqs. 81, 84, 86); p. 23 (Eq. 90); p. 24 (Eqs. 99-105).

**7. Dryland notes.** Fact: Rh responds to the top 0.2 m only and to water content relative to residual water, not to matric potential. The wet-end decline means rain pulses are damped once the soil exceeds ϑ′Wet. Inference: because the moisture function is a smooth logistic, it gives a small nonzero dry-end floor. The size of that floor cannot be judged without Table S4. Root respiration has no moisture control.

### YIBs (Yale Interactive terrestrial Biosphere model v1.0)

**1. Model, version, source.** YIBs v1.0, offline and embedded in NASA ModelE2. Source: Yue and Unger (2015), GMD 8, 2399-2417 (YIBs_Yue2015_GMD.pdf).

**2. Reco structure.** Ra = Ram + Rag, following TRIFFID (Clark et al. 2011) (Eq. 21, p. 7). Rh comes from a CASA-based scheme (Potter et al. 1993; Schaefer et al. 2008) with 12 pools: three live (leaf, root, wood) and nine dead (one coarse woody debris pool; surface structural, metabolic and microbial pools; soil structural, metabolic and microbial pools; slow; passive) (p. 8). NEP = −NEE = GPP − Ra − Rh (Eq. 32, p. 8).

**3. Ra.**
- Leaf dark respiration: Rd = 0.011 Vcmax (C3) or 0.025 Vcmax (C4) (Eq. 5 text, p. 4). Vcmax follows a Q10 function of Vcmax25; the Q10 value is not given (p. 4). Rd depends on leaf temperature and is integrated over canopy LAI (p. 7).
- Maintenance (Eq. 22, p. 7, read from page image): Ram = 0.012 × Rd × (β + (Nr + Nw)/Nl). Here 0.012 converts mol CO2 m⁻² s⁻¹ to kg C m⁻² s⁻¹, and β is the soil water stress factor. The leaf term is scaled by β; root and stem terms are not (as written).
- Nitrogen (Eqs. 23a-c, p. 7): Nl = n0 × Cl; Nr = nrl × n0 × Cr; Nw = nwl × n0 × η × H × LAI. n0 is leaf N (kg N per kg C), nrl and nwl are root:leaf and stem:leaf N ratios, η is the live stem mass scaling (kg C m⁻¹ LAI⁻¹), and H is tree height.
- Values (Table 1, p. 4):
  - n0: 0.06 TDA, 0.073 GRAC3, 0.06 GRAC4, 0.06 SHR, 0.046 DBF, 0.033 ENF, 0.046 EBF, 0.073 CROC3, 0.06 CROC4.
  - nrl: 0.5 TDA, 1 GRAC3, 1 GRAC4, 0.5 SHR, 0.5 DBF, 0.75 ENF, 0.5 EBF, 1 CROC3, 1 CROC4.
  - nwl: 0.1 for trees, shrubs and tundra; 1 for grass and crops.
  - η = 0.01 for all PFTs.
- β (p. 4): from Porporato et al. (2001), stomatal conductance (and β) decreases linearly between PFT-specific s* (stress onset) and s_wilt, using soil water volumetric saturation in six soil layers. The s* and s_wilt values are not given in the main text.
- Growth (Eq. 24, p. 7): Rag = rg × (GPP − Ram), with rg = 0.2 for all PFTs.

**4. Rh** (Eqs. 27-31, p. 8):
- Loss from pool j to pool i: Lj→i = fj→i × kj × Cj. Gain of pool i: Gj→i = ej→i × Lj→i. Respired: Rj→i = (1 − ej→i) × Lj→i. Rh = Σ Rj→i.
- kj "is dependent on soil temperature, moisture, and texture" (p. 8). **The functional forms of the temperature and moisture dependence, base rates, efficiencies ej→i and the moisture variable are not documented in this paper.** The paper refers to Schaefer et al. (2008), not staged.
- No O2, depth, frozen-soil or N modifiers are documented. Fixed N levels (p. 9).

**5. Time step.** Offline YIBs is hourly; online YIBs is half-hourly (p. 1). The integration time step in ModelE2 is 30 min (p. 9). Vegetation carbon (Cveg) is updated every 10 days (p. 7). The time step for the CASA soil pools is not documented.

**6. Pages.** p. 1; p. 4 (Rd, β, Table 1); p. 7 (Eqs. 21-24); p. 8 (Eqs. 27-32); p. 9.

**7. Dryland notes.** Fact: β multiplies only the leaf part of Ram, so leaf maintenance respiration falls with soil drying while root and stem maintenance do not. Fact: the Rh moisture function is not given here, so this document cannot supply a dryland Rh form. Inference: as a CASA derivative it likely follows CASA moisture scalars, but this is unverified from these sources.

### GISS Ent Terrestrial Biosphere Model

**1. Model, version, source.** Ent TBM, site-level evaluation, offline or coupled to the GISS GCM land model (six soil layers to 3.5 m). Source: Kim et al. (2015), GMD 8, 3837-3865 (GISS-Ent_Kim2015_GMD.pdf).

**2. Reco structure.** Ra = maintenance respiration (a function of biomass and temperature) + "activity growth respiration" or "light growth respiration" (a function of gross assimilation) + tissue growth or "biosynthesis" respiration (a function of new growth or turnover) (pp. 3, 17). Rh comes from a CASA′ soil model (as in NCAR CSM 1.4/CLM 3.0) with three litter pools and nine soil C pools (12 in total), simulated for the top 30 cm only; an optional 30-100 cm layer was not run (p. 20).

**3. Ra.** Only described qualitatively; **no Ra equations are given.** Table D2 lists a "Respiration parameter r" (dimensionless) with values 1.2 (Hyytiälä ENF), 0.6 (Harvard Forest), 0.6 (MMSF), 0.5 (Tonzi oak) and 1.2 (Vaira/Tonzi grass) (p. 24). Its role is not defined in the text. The temperature used, Q10 and the growth fraction are not documented.

**4. Rh** (Appendix B, pp. 20-22; equations read from page images):
- Pool turnover rates, annk (yr⁻¹), from the CASA′ code (Table B1, p. 20):
  - Surface metabolic 14.8 (25 d); surface structural 3.9 (94 d).
  - Soil metabolic 18.5 (20 d); soil structural 4.9 (74 d).
  - Coarse woody debris (CWD) 0.2424 (4.1 yr).
  - Surface microbial 6 (60 d); soil microbial 7.3 (50 d).
  - Slow 0.2 (5 yr); passive 0.002 (500 yr).
  - Litter: annklit = 1/lrage (leaf and root litter age) or 1/woodage (Table D2: lrage 0.75-4.0 yr, woodage 42-245 yr).
- Crop-only multipliers: fact_soilmic = 1.25, fact_slow = 1.5, fact_passive = 1.5.
- Respiration efficiencies (Table B2, p. 21): eff ranges from 0.4 to 0.7 for most pathways. Pathways 12-13 use eff = 0.85 − 0.68 × (silt + sand fraction), and frac_donor depends on clay and lignin.
- The way the rate and scalars combine (k = annk × f_T × f_W) is not written in the paper. It is implied by "temperature and moisture responses of respiration" replacing CASA′ functions (inference).
- **Temperature, piecewise-linear default** (Eq. B1, p. 21), using soil temperature (°C) weighted over the upper 30 cm (p. 20):
  - f_T = 0.04607913 for Tsoil ≤ 0 °C
  - f_T = ((1 − 0.04607913)/(30 − 0)) × Tsoil + 0.04607913 for 0 < Tsoil ≤ 30 °C
  - f_T = 1 for Tsoil ≥ 30 °C
  - It has no decline above 30 °C because no data were available above 30 °C. It was fit to Del Grosso et al. (2005).
- **Temperature, Q10 option** (Eq. B2, p. 21): the original CASA′ form, "if there are no computational constraints". It is printed as f_T = Q10 × (Tsoil − 30.0)/10.0, with "Q10 has a typical value of 2.0". The exponent appears to have been lost in typesetting. Fig. B2a shows the CASA′ Q10 curve equal to 1 at 30 °C and rising exponentially, which matches f_T = Q10^((Tsoil − 30)/10) (inference).
- **Moisture** (Eq. B3, p. 22):
  - f_W = 0 for REW ≤ 0
  - f_W = REW/0.7 for 0 < REW ≤ 0.7
  - f_W = 1 for REW ≥ 0.7
  - REW (relative extractable water) is "the fraction of saturation above the hygroscopic point". Fig. B2 defines REW = (WC − watdry)/(watsat − watdry). The hygroscopic point is estimated as half the wilting point (p. 21). The same paragraph then says "we use this version of Ent relying on the wilting point as the point of minimum available soil moisture" (p. 21), so the dry anchor is described inconsistently.
  - The main text describes it as a linear function of soil saturation percent S with a plateau for S > Sopt = 70 % (p. 13).
  - Input moisture is volumetric soil moisture from the land surface hydrology, weighted over the upper 30 cm (p. 20).
- Dry end: f_W = 0 at REW = 0, a hard zero with no floor. No decline when wet: the authors say an optimum with a decline at saturation would be more realistic but they have no data (pp. 21-22).
- No O2 or N rate modifier. Frozen soil enters only through the f_T floor below 0 °C.

**5. Time step.** Biophysics runs at the GCM/LSM physical time step (about half-hourly) (pp. 3, 8). Respiration and transfer efficiencies are "for the physical time step" (Table B2 note, p. 21). Carbon allocation is daily (p. 3).

**6. Pages.** p. 3 (Ra overview, time step); p. 4 (CASA′ functions replaced); p. 13 (S plateau at 70 %); p. 14 (missed rain pulses); p. 17 (respiration streams); p. 20 (Appendix B1, Table B1, 30 cm); p. 21 (Eqs. B1-B2, Table B2, Fig. B2); p. 22 (Eq. B3); p. 24 (Table D2).

**7. Dryland notes.** Fact: the moisture function goes linearly to zero at REW = 0 with no floor, and it uses one 0-30 cm layer. Fact: at Vaira Ranch (Mediterranean annual grassland), the model failed to capture Reco pulses after dry-season rain (pp. 13-14). The authors attribute this to having no separate litter layer and to litter quality. Inference: the linear REW form fitted to Del Grosso et al. (2005) grassland data is simple to apply to chamber data, but the definition of the dry anchor (hygroscopic point versus wilting point) must be fixed by the user.

### MATSIRO6 (leaf respiration only)

**1. Model, version, source.** MATSIRO6, the land surface model of MIROC6. Source: MATSIRO6 Document Writing Team (2021), Description of MATSIRO6, CCSR Report No. 66 (MATSIRO6_Description2021.pdf). The photosynthesis and stomatal code is taken from SiB2 "virtually unchanged" (p. 22).

**2. Reco structure.** Only leaf dark respiration within net photosynthesis is documented: An = A − Rd (Eq. 5.13, p. 24). There is no carbon cycle, stem or root respiration, growth respiration or Rh in this document.

**3. Ra (leaf only)** (Eqs. 5.14-5.20, p. 24; read from page image):
- Rd = fd × Vm, where fd is the "respiratory coefficient", a constant set by vegetation type (value not given).
- Vm = Vmax × f_T(Tc) × f_w.
- For Rd: f_T(Tc) = 2^QT / {1 + exp[s5 (Tc − s6)]}, with QT = (Tc − 298)/10. This is a Q10 of 2 referenced to 298 K, with a logistic high-temperature cut-off. s5 and s6 are vegetation-type constants (values not given). Tc is canopy temperature (K).
- Soil moisture factor (Eqs. 5.1-5.2, p. 22): f_w(k) = [1 + exp(0.02 (ψcr − ψk))]⁻¹ per layer, and f_w = Σk f_w(k) × froot(k). ψk is the soil matric potential of layer k (m) and froot is the root fraction. The ψcr value is not given.
- So leaf respiration is scaled by root-zone water stress through Vm.
- Rd scales with canopy depth through favr = (1 − exp(−fatn a L))/(fatn a) (Eqs. 5.22-5.23, pp. 24-25).

**4. Rh.** Not documented (outside the scope of this document).

**5. Time step.** Not documented for Rd. Rd presumably runs at the land-model time step Δt_L (inference; p. 32 refers to Δt_L), but no value is given.

**6. Pages.** p. 22 (Eqs. 5.1-5.2); p. 24 (Eqs. 5.13-5.20).

**7. Dryland notes.** Fact: leaf respiration drops with soil drying because Rd is proportional to Vm, which includes f_w. Inference: this couples leaf respiration to photosynthetic down-regulation under drought, which may underestimate dry-period leaf respiration compared with observations.

### INM-CM5

**1. Model, version, source.** INMCM5 (INM-CM5), 2° × 1.5°, 73 levels. Sources: Volodin et al. (2017), Clim. Dyn. (INM-CM5_Volodin2017_ClimDyn.pdf); Volodin and Gritsun (2018), ESD 9, 1235-1242 (INM-CM5_Volodin2018_ESD.pdf).

**2-5.** **Not documented.** The 2017 paper states only that INMCM5 "has a carbon cycle module (Volodin 2007), where atmospheric CO2 concentration, carbon in vegetation, soil and ocean are calculated. In soil, a single carbon pool is considered" (p. 4). It also attributes the early timing of the net carbon flux to "different behavior of plant and soil respiration in the model and reality" (p. 15). The land scheme follows Volodin and Lykossov (1998), with soil temperature and moisture at 23 levels to 10 m; actual vegetation and LAI depend on root-zone soil moisture and soil temperature (p. 2). There are no respiration equations, temperature or moisture functions, or parameters. The 2018 ESD paper contains no land carbon or respiration description.

**6. Pages.** 2017: p. 2 (land surface), p. 4 (single soil C pool), p. 15 (carbon cycle results).

**7. Dryland notes.** Fact: there is nothing usable in these documents. The formulation is in Volodin (2007), which was not staged.

### HAL (MRI-ESM2)

The HAL document was not staged because an earlier check found no description of land respiration in it; nothing is reported here.
