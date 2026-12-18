function cov_bound = compute_finite_tiling_bound(sleeping_cells, u_beams, cfg, delta_c)
%COMPUTE_FINITE_TILING_BOUND  Finite-tiling HAPS coverage ceiling of Lemma 2, Eq. (36).
%
%   cov_bound = compute_finite_tiling_bound(sleeping_cells, u_beams, cfg, delta_c)
%   evaluates 1 - (1 / W) * sum_c l_c, where l_c = delta_c * Delta_b * H_e / cos^3(theta_c)
%   sums over the K - |B| interior crossovers between adjacent beams of the same block.

    if nargin < 4 || isempty(delta_c)
        delta_c = compute_crossover_outage_frac(cfg);
    end
    cells = sort(unique(sleeping_cells(:)));
    if isempty(cells)
        cov_bound = NaN;
        return;
    end
    W_m  = numel(cells) * cfg.geom.d_RSU;
    He   = cfg.derived.H_e;
    lost_m = 0.0;

    blocks = find_contiguous_blocks(cells);
    for b = 1:size(blocks, 1)
        [~, ~, ~, u_a] = compute_geometry((blocks(b, 1) - 1) * cfg.geom.d_RSU, cfg);
        [~, ~, ~, u_b] = compute_geometry(blocks(b, 2) * cfg.geom.d_RSU, cfg);
        u_blk = u_beams(u_beams >= u_a & u_beams <= u_b);
        for j = 1:(numel(u_blk) - 1)
            u_cross = 0.5 * (u_blk(j) + u_blk(j + 1));
            step_u  = u_blk(j + 1) - u_blk(j);
            cos_th  = sqrt(max(1.0 - u_cross ^ 2, 1.0e-12));
            lost_m  = lost_m + delta_c * step_u * He / (cos_th ^ 3);
        end
    end
    cov_bound = max(0.0, 1.0 - lost_m / W_m);
end
