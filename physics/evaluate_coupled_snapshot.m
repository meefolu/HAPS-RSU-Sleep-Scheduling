function out = evaluate_coupled_snapshot(sleeping_cells, pos_m, cfg, rng_stream, max_sub, want_detail)
%EVALUATE_COUPLED_SNAPSHOT  Coupled physical-layer Monte Carlo evaluation, Eqs. (13)-(19).
%
%   out = evaluate_coupled_snapshot(sleeping_cells, pos_m, cfg, rng_stream)
%   provisions spot beams for sleeping_cells, associates each HAPS-served
%   vehicle with the strongest beam (nearest in direction cosine u), and
%   estimates ergodic spectral efficiency and coverage probability over cfg.sim.N_MC
%   joint realisations of rank-one Rician fading (Eq. 15) and direction-cosine
%   pointing error (Eqs. 13-14) with invisible-region rejection.
%
%   All randomness is drawn exclusively from rng_stream (no global RNG state).

    if nargin < 5 || isempty(max_sub)
        max_sub = cfg.sim.max_eval_veh;
    end
    if nargin < 6
        want_detail = false;
    end

    cells = sort(unique(sleeping_cells(:)));
    blocks = find_contiguous_blocks(cells);
    out = struct( ...
        'K',              0, ...
        'blocks',         size(blocks, 1), ...
        'C',              0.0, ...
        'n_haps',         0, ...
        'cov_haps',       NaN, ...
        'load_viol',      0, ...
        'rate_viol_frac', 0.0, ...
        'max_load',       0, ...
        'loads',          zeros(0, 1));

    if isempty(cells)
        return;
    end

    [u_beams, K] = provision_beams(cells, cfg);
    pos_m = pos_m(:);
    cell_of = min(max(floor(pos_m / cfg.geom.d_RSU) + 1, 1), cfg.geom.N);
    is_served = ismember(cell_of, cells);
    vpos = pos_m(is_served);

    out.K = K;
    out.n_haps = numel(vpos);
    if isempty(vpos)
        return;
    end

    [~, theta_all, ~, u_all] = compute_geometry(vpos, cfg);
    [~, assign] = min(abs(u_all - u_beams.'), [], 2);
    loads = accumarray(assign, 1, [K, 1]);
    out.loads     = loads;
    out.max_load  = max(loads);
    out.load_viol = sum(loads > cfg.derived.n_max);

    % Optional vehicle subsampling when HAPS-served vehicle count exceeds max_sub
    idx = (1:numel(vpos))';
    if numel(vpos) > max_sub
        idx = sort(randperm(rng_stream, numel(vpos), max_sub))';
    end

    su = u_all(idx);
    sth = theta_all(idx);
    sa = assign(idx);
    V = numel(su);

    L_lin = 10.0 .^ (compute_path_loss_db(vpos(idx), cfg) / 10.0);
    Grx   = cfg.derived.G_rx_lin;
    rho   = cfg.radio.reuse;
    subband = mod((0:K - 1)', rho);
    co_mask = (subband(sa) == subband.');           % V x K co-channel interference mask

    kappa = cfg.derived.kappa_lin;
    sp    = cfg.derived.sigma_plat_rad;
    sc    = cfg.derived.sigma_cal_rad;
    M     = cfg.radio.M;
    q_el  = cfg.radio.element_q;
    Gmax  = cfg.derived.G_max;
    Ptx   = cfg.radio.P_tx;
    noise_band = cfg.derived.N0B / rho;
    gth   = cfg.derived.gamma_th_lin;
    use_legacy_proj = strcmpi(cfg.channel.pointing_mode, 'legacy_polar_projected');
    cosT_legacy = sqrt(max(1.0 - u_beams.^2, 0.0)).';

    % Range-dependent free-space + atmospheric factor (excluding element factor)
    range_factor = Ptx * Grx * Gmax ./ L_lin;       % V x 1

    acc_se  = zeros(V, 1);
    acc_cov = zeros(V, 1);
    lin_idx = sub2ind([V, K], (1:V)', sa);
    chunk_sz = max(1, floor(8.0e5 / max(V * K, 1)));
    done = 0;

    while done < cfg.sim.N_MC
        n = min(chunk_sz, cfg.sim.N_MC - done);

        % Eq. (13): common-mode platform attitude error + per-beam calibration residual
        d_plat_x = sp * randn(rng_stream, n, 1, 1);
        d_plat_y = sp * randn(rng_stream, n, 1, 1);
        d_cal_x  = sc * randn(rng_stream, n, 1, K);
        d_cal_y  = sc * randn(rng_stream, n, 1, K);

        if use_legacy_proj
            cK = reshape(cosT_legacy, 1, 1, K);
            du = reshape(su, 1, V, 1) - reshape(u_beams, 1, 1, K) - (d_plat_x + d_cal_x) .* cK;
            dv = d_plat_y + d_cal_y;
            cos_th_eff = reshape(cos(sth), 1, V, 1);
        else
            % Exact Eq. (14): direction-cosine perturbation with invisible-region rejection
            dx_tot = d_plat_x + d_cal_x;            % n x 1 x K
            dy_tot = d_plat_y + d_cal_y;            % n x 1 x K
            u_eff  = reshape(su, 1, V, 1) + dx_tot; % n x V x K
            v_eff  = repmat(dy_tot, 1, V, 1);       % n x V x K
            r2     = u_eff .^ 2 + v_eff .^ 2;

            % Reject and redraw any realization entering the invisible region r2 > 1
            invalid_mc = any(any(r2 > 1.0, 3), 2);
            guard_iter = 0;
            while any(invalid_mc)
                guard_iter = guard_iter + 1;
                if guard_iter > 100
                    error('evaluate_coupled_snapshot:InvisibleRegionLoop', ...
                          'Exceeded 100 redraw iterations for invisible-region rejection.');
                end
                bad_rows = find(invalid_mc);
                nb = numel(bad_rows);
                d_plat_x(bad_rows, 1, 1) = sp * randn(rng_stream, nb, 1, 1);
                d_plat_y(bad_rows, 1, 1) = sp * randn(rng_stream, nb, 1, 1);
                d_cal_x(bad_rows, 1, :)  = sc * randn(rng_stream, nb, 1, K);
                d_cal_y(bad_rows, 1, :)  = sc * randn(rng_stream, nb, 1, K);

                dx_sub = d_plat_x(bad_rows, 1, 1) + d_cal_x(bad_rows, 1, :);
                dy_sub = d_plat_y(bad_rows, 1, 1) + d_cal_y(bad_rows, 1, :);
                u_eff(bad_rows, :, :) = reshape(su, 1, V, 1) + dx_sub;
                v_eff(bad_rows, :, :) = repmat(dy_sub, 1, V, 1);
                r2(bad_rows, :, :)    = u_eff(bad_rows, :, :) .^ 2 + v_eff(bad_rows, :, :) .^ 2;
                invalid_mc = any(any(r2 > 1.0, 3), 2);
            end

            du = u_eff - reshape(u_beams, 1, 1, K);
            dv = v_eff;
            cos_th_eff = sqrt(max(1.0 - r2, 0.0));
        end

        % Eq. (5): composite directional gain |AF|^2 * cos^q(theta^eff)
        G_pat = (cos_th_eff .^ q_el) .* compute_array_factor(du, M) .* compute_array_factor(dv, M);

        % Eq. (15): rank-one Rician fading with unit mean power E[|g|^2] = 1
        phi_los = 2.0 * pi * rand(rng_stream, n, V);
        h_los   = sqrt(kappa / (kappa + 1.0)) * exp(1i * phi_los);
        h_nlos  = sqrt(1.0 / (2.0 * (kappa + 1.0))) * ...
                  (randn(rng_stream, n, V) + 1i * randn(rng_stream, n, V));
        g_fade  = abs(h_los + h_nlos) .^ 2;

        % Eq. (16): received signal, co-channel interference, and SINR
        rx_pow  = g_fade .* reshape(range_factor, 1, V) .* G_pat;
        rx_flat = reshape(rx_pow, n, V * K);
        sig_pow = rx_flat(:, lin_idx);
        int_pow = max(sum(rx_pow .* reshape(co_mask, 1, V, K), 3) - sig_pow, 0.0);
        gamma   = sig_pow ./ (noise_band + int_pow);

        acc_se  = acc_se  + sum(log2(1.0 + gamma), 1).';
        acc_cov = acc_cov + sum(gamma >= gth, 1).';
        done    = done + n;
    end

    se_veh   = acc_se  / cfg.sim.N_MC;
    cov_veh  = acc_cov / cfg.sim.N_MC;
    rate_veh = cfg.radio.alpha * (cfg.radio.B / rho) * se_veh ./ loads(sa);

    out.cov_haps       = mean(cov_veh);
    out.rate_viol_frac = mean(rate_veh < cfg.traffic.rho0);

    % Eq. (19): aggregate HAPS offloading capacity
    unique_beams = unique(sa);
    C_total = 0.0;
    for j = unique_beams.'
        C_total = C_total + cfg.radio.alpha * (cfg.radio.B / rho) * mean(se_veh(sa == j));
    end
    n_active_beams = nnz(loads);
    if numel(unique_beams) < n_active_beams && ~isempty(unique_beams)
        C_total = C_total * (n_active_beams / numel(unique_beams));
    end
    out.C = C_total;

    if want_detail
        out.se      = se_veh;
        out.covp    = cov_veh;
        out.rate    = rate_veh;
        out.u_beams = u_beams;
        out.assign  = assign;
        out.idx     = idx;
    end
end
