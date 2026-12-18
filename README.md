# Capacity-Coupled Roadside-Unit Sleep Scheduling for HAPS-Assisted Rural Corridors: Per-Beam Load Certificates and a Net-Energy Break-Even Condition

This repository provides the MATLAB simulation code supporting the manuscript “Capacity-Coupled Roadside-Unit Sleep Scheduling for HAPS-Assisted Rural Corridors: Per-Beam Load Certificates and a Net-Energy Break-Even Condition” (Manuscript ID: ADHOC-D-26-03272).

The implementation investigates energy-efficient RSU sleep scheduling in HAPS-assisted rural highway corridors, accounting for beam-count-dependent interference, per-beam traffic-load constraints, capacity envelopes, and net-energy break-even conditions. It includes optimisation algorithms, Monte Carlo simulations, validation procedures, and scripts for reproducing the numerical results.

## Quick Start (Fresh MATLAB Session)

```matlab
% Full pipeline: automated tests -> simulations -> tables -> IEEE figures
run_all();

% Fast smoke check with 2 diurnal replications
run_all('n_days', 2);
```

Every execution writes into a timestamped directory `output/run_YYYYMMDD_HHMMSS/` with subdirectories `data/`, `tables/`, and `figures/`, ensuring previous runs are never overwritten or mixed.

## Directory Structure

- `run_all.m` — Single master entry point (`config` -> `validation` -> `experiments` -> `tables` -> `figures`).
- `config/` — Single authoritative parameter factory (`build_config.m`) and isolated `MRG32k3a` substream manager (`init_rng_streams.m`).
- `physics/` — Stateless physical-layer models: 3D/2D geometry with $H_e = H - h_r$ (`compute_geometry.m`), planar array factor (`compute_array_factor.m`, `compute_antenna_gain.m`), ITU-R P.676-12 gaseous loss (`compute_gaseous_loss_db.m`), ITU-R P.618-13/P.838-3 rain loss (`compute_rain_loss_db.m`), link budget (`compute_link_budget.m`), contiguous $-3\text{ dB}$ beam tiling (`provision_beams.m`), Lemma 1 beam envelopes (`compute_beam_envelopes.m`), Lemma 2 crossover outage (`compute_crossover_outage_frac.m`, `compute_finite_tiling_bound.m`), exact Poisson and truncated-Gaussian traffic samplers (`sample_vehicle_positions.m`, `sample_vehicle_speeds.m`), coupled Monte Carlo SINR evaluator (`evaluate_coupled_snapshot.m`), Proposition 1 capacity envelopes (`compute_efficiency_bounds.m`, `compute_capacity_envelopes.m`), and exact sliding-window load certificates (`compute_load_certificates.m`).
- `energy/` — Terrestrial admission and carried load (`compute_offered_and_carried_load.m`), RSU power (`compute_rsu_power.m`), payload DC beam power (`compute_payload_beam_power.m`), Proposition 4 break-even power (`compute_breakeven_beam_power.m`), Cooper solar daylight model (`compute_solar_hours.m`), and exact diurnal energy/QoS metrics including state-transition energy (`compute_diurnal_energy_metrics.m`).
- `optimization/` — Load-certified restriction & relaxation MILP solver (`solve_schedule_milp.m`), Greedy Energy-Descending heuristic (`schedule_ged.m`), Certify-then-Verify (`schedule_verify_grow.m`), static-capacity runtime repair (`repair_schedule_load.m`), rate-aware repair (`repair_schedule_rate.m`), exact enumeration (`solve_exact_enumeration.m`), and snapshot scheduler orchestrator (`run_snapshot_schedulers.m`).
- `experiments/` — Reproducible diurnal and parametric sweep runners (`run_all_experiments.m`, `run_diurnal_day.m`).
- `validation/` — Automated 8-category test suite (`run_validation_suite.m`) and exhaustive $N=12$ envelope robustness audit (`audit_envelope_robustness.m`).
- `tables/` — CSV and IEEE booktabs LaTeX table generator (`generate_all_tables.m`).
- `figures/` — IEEE Transactions publication figure renderer (`generate_all_figures.m`, `ieee_figure_setup.m`, `export_ieee_figure.m`).
- `docs/` — Full cross-function audit and mathematical divergence report (`AUDIT_AND_REWRITE_REPORT.md`).

# Citation
If you use this code in your research, please cite the associated manuscript:

K. Popoola et al., "Capacity-Coupled Roadside-Unit Sleep Scheduling for HAPS-Assisted Rural Corridors: Per-Beam Load Certificates and a Net-Energy Break-Even Condition."

Manuscript ID: ADHOC-D-26-03272.

A permanent Zenodo DOI will be provided following the archived software release.