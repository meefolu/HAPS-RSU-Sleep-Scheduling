function cov_proxy = compute_cell_coverage_proxy(cfg, rng_stream, n_pts_per_cell)
%COMPUTE_CELL_COVERAGE_PROXY  Precomputable per-cell HAPS coverage proxy (Round-2).
%
%   cov_proxy = compute_cell_coverage_proxy(cfg, rng_stream, n_pts_per_cell)
%   evaluates the mean HAPS coverage probability across n_pts_per_cell uniform
%   test points per cell under the densest full-sleep tiling (1:N).

    if nargin < 3 || isempty(n_pts_per_cell)
        n_pts_per_cell = 40;
    end
    validateattributes(n_pts_per_cell, {'numeric'}, {'scalar', 'integer', '>=', 4});
    N = cfg.geom.N;
    d_RSU = cfg.geom.d_RSU;

    xs = zeros(N * n_pts_per_cell, 1);
    for c = 1:N
        grid_c = linspace((c - 1) * d_RSU, c * d_RSU, n_pts_per_cell + 2);
        xs((c - 1) * n_pts_per_cell + (1:n_pts_per_cell)) = grid_c(2:end - 1);
    end
    ev = evaluate_coupled_snapshot(1:N, xs, cfg, rng_stream, numel(xs), true);
    cell_of = min(max(floor(xs / d_RSU) + 1, 1), N);
    cov_proxy = accumarray(cell_of(ev.idx), ev.covp, [N, 1]) ./ ...
                max(accumarray(cell_of(ev.idx), 1, [N, 1]), 1);
end
