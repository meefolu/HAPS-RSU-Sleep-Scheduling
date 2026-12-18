function generate_all_figures(paths, visible)
%GENERATE_ALL_FIGURES  Render all IEEE Transactions manuscript figures from saved .mat files.
%
%   Strictly decoupled from simulation execution: loads saved datasets from
%   paths.data and writes editable .fig, vector PDF/EPS, and 600-dpi PNG
%   files to paths.figures using ieee_style.

    if nargin < 2 || isempty(visible)
        visible = false;
    end
    if ~exist(paths.figures, 'dir')
        mkdir(paths.figures);
    end

    fprintf('Rendering IEEE Transactions figures...\n');
    st1 = ieee_style('single', visible);
    st2 = ieee_style('double', visible);

    S_ill = load(fullfile(paths.data, 'illustrative_figures.mat'));
    S_bnd = load(fullfile(paths.data, 'exp_bound.mat'));
    S_ext = load(fullfile(paths.data, 'exp_exact.mat'));
    S_den = load(fullfile(paths.data, 'exp_density.mat'));
    S_sns = load(fullfile(paths.data, 'exp_sens.mat'));
    S_tmp = load(fullfile(paths.data, 'exp_temporal.mat'));
    S_eng = load(fullfile(paths.data, 'exp_energy.mat'));
    S_swp = load(fullfile(paths.data, 'exp_sweep.mat'));
    S_r2  = load(fullfile(paths.data, 'exp_round2.mat'));

    plot_f02_tiling(S_ill.fig_data.fig02,     paths.figures, st2);
    plot_f03_contour(S_ill.fig_data.fig03,    paths.figures, st2);
    plot_f04_envelope(S_ill.fig_data.fig04,   paths.figures, st2);
    plot_f05_bound(S_bnd.res_bound,           paths.figures, st1);
    plot_f06_exact(S_ext.res_exact,           paths.figures, st2);
    plot_f07_density(S_den.res_density,       paths.figures, st2);
    plot_f08_sensitivity(S_sns.res_sens,      paths.figures, st2);
    plot_f09_temporal(S_tmp.res_temporal,     paths.figures, st1);
    plot_f10_rain(S_ill.fig_data.fig10,       paths.figures, st1);
    plot_f11_secdf(S_ill.fig_data.fig11,      paths.figures, st2);
    plot_f12_netenergy(S_eng.res_energy,      paths.figures, st1);
    plot_f13_sweep(S_swp.res_sweep,           paths.figures, st2);
    plot_r2_figures(S_r2.res_r2,              paths.figures, st1, st2);
end

function plot_f02_tiling(d, fig_dir, st)
    fig = st.make_fig(3.6);
    C = st.colors;
    x_km = d.x_m / 1.0e3;

    ax1 = subplot(2, 1, 1, 'Parent', fig); hold(ax1, 'on');
    for c = d.cells
        patch(ax1, [c - 1, c, c, c - 1] * 2.0, [5, 5, 40, 40], C(2, :), ...
              'FaceAlpha', 0.08, 'EdgeColor', 'none');
    end
    for j = 1:d.K
        plot(ax1, x_km, 10.0 * log10(max(d.G_beams(:, j), 1.0e-12)), ...
             'Color', [0.55, 0.55, 0.55], 'LineWidth', 0.5);
    end
    plot(ax1, x_km, 10.0 * log10(max(d.G_serv, 1.0e-12)), 'k-', 'LineWidth', st.line_width);
    plot(ax1, [d.x_nadir, d.x_nadir] / 1.0e3, [5, 40], '-.', 'Color', C(1, :), 'LineWidth', 0.9);
    xlim(ax1, [0, 50]); ylim(ax1, [5, 40]);
    st.apply_axes(ax1);
    ylabel(ax1, 'Beam Gain (dBi)', 'FontSize', st.label_size);

    ax2 = subplot(2, 1, 2, 'Parent', fig); hold(ax2, 'on');
    for c = d.cells
        patch(ax2, [c - 1, c, c, c - 1] * 2.0, [-8, -8, 40, 40], C(2, :), ...
              'FaceAlpha', 0.08, 'EdgeColor', 'none');
    end
    h1 = plot(ax2, x_km, 10.0 * log10(max(d.G_serv, 1.0e-12)), '-',  'Color', C(1, :));
    h2 = plot(ax2, x_km, 10.0 * log10(d.G_int),                '--', 'Color', C(2, :));
    h3 = plot(ax2, x_km, d.sir_db,                             '-.', 'Color', C(3, :));
    plot(ax2, [0, 50], [d.gamma_th_dB, d.gamma_th_dB], 'k:', 'LineWidth', 0.9);
    xlim(ax2, [0, 50]); ylim(ax2, [-8, 40]);
    st.apply_axes(ax2);
    xlabel(ax2, 'Position Along Corridor $p$ (km)', 'FontSize', st.label_size);
    ylabel(ax2, 'Level (dB / dBi)', 'FontSize', st.label_size);
    lgd = legend(ax2, [h1, h2, h3], {'Serving beam', 'Aggregate co-channel', '$\mathrm{SIR}$'}, ...
                 'Location', 'northeast', 'Orientation', 'horizontal');
    st.style_legend(lgd);

    st.export(fig, fullfile(fig_dir, 'F02_beam_tiling'));
end

function plot_f03_contour(d, fig_dir, st)
    fig = st.make_fig(4.0);
    X_km = d.X_m / 1.0e3;
    Y_km = d.Y_m / 1.0e3;

    ax1 = subplot(2, 1, 1, 'Parent', fig);
    contourf(ax1, X_km, Y_km, max(d.cmp_dbi, 10.0), 10:1:38, 'LineColor', 'none'); hold(ax1, 'on');
    for j = 1:d.K
        G_j = d.G_3d(:, :, j);
        contour(ax1, X_km, Y_km, G_j, [0.5, 0.5] * max(G_j(:)), 'w-', 'LineWidth', 0.5);
    end
    colormap(ax1, parula);
    cb1 = colorbar(ax1);
    st.style_colorbar(cb1, 'Composite Gain (dBi)');
    st.apply_axes(ax1);
    ylabel(ax1, 'Cross-Corridor (km)', 'FontSize', st.label_size);

    ax2 = subplot(2, 1, 2, 'Parent', fig);
    contourf(ax2, X_km, Y_km, max(min(d.sir_db, 16.0), -8.0), -8:1:16, 'LineColor', 'none'); hold(ax2, 'on');
    contour(ax2, X_km, Y_km, d.sir_db, [d.gamma_th_dB, d.gamma_th_dB], 'k--', 'LineWidth', 0.8);
    colormap(ax2, parula);
    cb2 = colorbar(ax2);
    st.style_colorbar(cb2, '$\mathrm{SIR}$ (dB)');
    st.apply_axes(ax2);
    xlabel(ax2, 'Along-Corridor Position $p$ (km)', 'FontSize', st.label_size);
    ylabel(ax2, 'Cross-Corridor (km)', 'FontSize', st.label_size);

    st.export(fig, fullfile(fig_dir, 'F03_ground_contours'));
end

function plot_f04_envelope(d, fig_dir, st)
    fig = st.make_fig();
    C = st.colors;
    S = d.S;

    ax1 = subplot(1, 2, 1, 'Parent', fig); hold(ax1, 'on');
    fill(ax1, [S; flipud(S)], [d.K_check; flipud(d.K_hat)], C(1, :), 'FaceAlpha', 0.20, 'EdgeColor', C(1, :), 'LineStyle', '--');
    fill(ax1, [S; flipud(S)], [d.K_min;   flipud(d.K_max)], C(2, :), 'FaceAlpha', 0.45, 'EdgeColor', C(2, :), 'LineStyle', '-');
    st.apply_axes(ax1);
    xlabel(ax1, 'Sleep Cardinality $S$ (-)', 'FontSize', st.label_size);
    ylabel(ax1, 'Active Spot Beams $K$ (-)', 'FontSize', st.label_size);
    lgd1 = legend(ax1, {'Envelope $[\check{K}, \hat{K}]$', 'Exhaustive range'}, 'Location', 'northwest');
    st.style_legend(lgd1);

    ax2 = subplot(1, 2, 2, 'Parent', fig); hold(ax2, 'on');
    fill(ax2, [S; flipud(S)], [d.C_check_Mbps; flipud(d.C_hat_Mbps)], C(1, :), 'FaceAlpha', 0.20, 'EdgeColor', C(1, :), 'LineStyle', '--');
    fill(ax2, [S; flipud(S)], [d.C_min_Mbps;   flipud(d.C_max_Mbps)], C(3, :), 'FaceAlpha', 0.45, 'EdgeColor', C(3, :), 'LineStyle', '-');
    st.apply_axes(ax2);
    xlabel(ax2, 'Sleep Cardinality $S$ (-)', 'FontSize', st.label_size);
    ylabel(ax2, 'Offloading Capacity $C_t$ (Mbit/s)', 'FontSize', st.label_size);
    lgd2 = legend(ax2, {'Envelope $[\check{C}, \hat{C}]$', 'Exhaustive range'}, 'Location', 'northwest');
    st.style_legend(lgd2);

    st.export(fig, fullfile(fig_dir, 'F04_envelopes'));
end

function plot_f05_bound(R, fig_dir, st)
    rows = R.rows;
    fig = st.make_fig(2.8);
    ax = axes(fig); hold(ax, 'on');
    C = st.colors; mk = st.markers;
    Ms = [20, 40];

    for q = 1:2
        s = rows([rows.M] == Ms(q));
        plot(ax, [s.bound], [s.cov], mk{q}, 'Color', C(q, :), 'MarkerFaceColor', C(q, :), ...
             'MarkerSize', st.marker_size, 'LineStyle', 'none');
    end
    plot(ax, [0.6, 1.0], [0.6, 1.0], 'k-', 'LineWidth', 0.8);
    plot(ax, [0.767, 0.767], [0.6, 1.0], 'k:', 'LineWidth', 0.8);
    xlim(ax, [0.6, 1.0]); ylim(ax, [0.6, 1.0]);
    st.apply_axes(ax);
    xlabel(ax, 'Finite-Tiling Coverage Bound (Lemma 2)', 'FontSize', st.label_size);
    ylabel(ax, 'Simulated HAPS Coverage $\mathcal{P}_{\mathrm{cov}}^{\mathrm{HAPS}}$', 'FontSize', st.label_size);
    lgd = legend(ax, {'$M = 20$', '$M = 40$', '$1:1$ Identity', 'Long-block limit'}, 'Location', 'northwest');
    st.style_legend(lgd);

    st.export(fig, fullfile(fig_dir, 'F05_coverage_bound'));
end

function plot_f06_exact(R, fig_dir, st)
    rows = R.rows;
    fig = st.make_fig(2.6);
    ls = st.styles; mk = st.markers;
    keys = {'P_relax', 'P_exact', 'P_cv', 'P_cert', 'P_screp', 'P_ged'};
    labs = {'Relaxation $\hat{\mathcal{P}}$', 'Exact optimum $\mathcal{P}_0$', ...
            'Certify-then-verify', 'Load-certified $\check{\mathcal{P}}$', 'SC (repaired)', 'GED'};
    cols = st.colors([6, 4, 3, 1, 2, 5], :);

    for rho = 1:2
        ax = subplot(1, 2, rho, 'Parent', fig); hold(ax, 'on');
        s = rows([rows.rho] == rho);
        lams = unique([s.lam]);
        for q = 1:numel(keys)
            mu_y = zeros(size(lams));
            ci_y = zeros(size(lams));
            for il = 1:numel(lams)
                sub = s([s.lam] == lams(il));
                stats = ci95_stats(1.0 - [sub.(keys{q})] ./ [sub.Pref]);
                mu_y(il) = stats(1);
                ci_y(il) = stats(2);
            end
            idx = mod(q - 1, numel(ls)) + 1;
            errorbar(ax, lams, mu_y, ci_y, [ls{idx} mk{idx}], 'Color', cols(q, :), ...
                     'MarkerSize', st.marker_size, 'CapSize', 2.5);
        end
        st.apply_axes(ax);
        xlabel(ax, 'Linear Vehicle Density $\lambda_\ell$ (veh/km)', 'FontSize', st.label_size);
        if rho == 1
            ylabel(ax, 'Terrestrial $\mathrm{ESR}$ (-)', 'FontSize', st.label_size);
        else
            lgd = legend(ax, labs, 'Location', 'southwest');
            st.style_legend(lgd);
        end
    end

    st.export(fig, fullfile(fig_dir, 'F06_exact_benchmark'));
end

function plot_f07_density(R, fig_dir, st)
    rows = R.rows;
    fig = st.make_fig(2.6);
    C = st.colors;

    for rho = 1:2
        p = build_config('radio.reuse', rho);
        w_out = compute_beam_footprint(p.derived.x_nadir + 15.0e3, p);
        w_nad = compute_beam_footprint(p.derived.x_nadir + 1.0e3, p);
        lam_on  = (p.derived.n_max / w_out) * 1.0e3;
        lam_nad = (p.derived.n_max / w_nad) * 1.0e3;

        ax = subplot(1, 2, rho, 'Parent', fig); hold(ax, 'on');
        patch(ax, [lam_on, lam_nad, lam_nad, lam_on], [-0.03, -0.03, 1.05, 1.05], C(5, :), ...
              'FaceAlpha', 0.15, 'EdgeColor', 'none');
        s = rows([rows.rho] == rho & [rows.lam] <= 14);
        lam = [s.lam];
        F  = reshape([s.Fsleep],    2, []).';
        Fv = reshape([s.Fsleep_cv], 2, []).';
        cv = reshape([s.cov_haps],  2, []).';
        errorbar(ax, lam, F(:, 1),  F(:, 2),  '-o',  'Color', C(1, :), 'MarkerFaceColor', C(1, :), 'MarkerSize', st.marker_size, 'CapSize', 2.5);
        errorbar(ax, lam, Fv(:, 1), Fv(:, 2), '--s', 'Color', C(3, :), 'MarkerFaceColor', C(3, :), 'MarkerSize', st.marker_size, 'CapSize', 2.5);
        errorbar(ax, lam, cv(:, 1), cv(:, 2), ':^',  'Color', C(2, :), 'MarkerFaceColor', C(2, :), 'MarkerSize', st.marker_size, 'CapSize', 2.5);
        ylim(ax, [-0.03, 1.05]); xlim(ax, [0, 15]);
        st.apply_axes(ax);
        xlabel(ax, 'Linear Vehicle Density $\lambda_\ell$ (veh/km)', 'FontSize', st.label_size);
        if rho == 1
            ylabel(ax, 'Fraction (-)', 'FontSize', st.label_size);
            lgd = legend(ax, {'Predicted collapse band', '$F_{\mathrm{sleep}}$ (load-certified)', ...
                              '$F_{\mathrm{sleep}}$ (CV)', '$\mathcal{P}_{\mathrm{cov}}^{\mathrm{HAPS}}$'}, ...
                         'Location', 'southwest');
            st.style_legend(lgd);
        end
    end

    st.export(fig, fullfile(fig_dir, 'F07_density_collapse'));
end

function plot_f08_sensitivity(R, fig_dir, st)
    fig = st.make_fig(2.2);
    C = st.colors;
    vars = {'sigma_plat_deg', 'sigma_cal_deg', 'kappa_dB', 'R001'};
    xl = {'$\sigma_{\mathrm{plat}}$ (deg)', '$\sigma_{\mathrm{cal}}$ (deg)', ...
          '$\kappa$ (dB)', '$R_{0.01}$ (mm/h)'};

    for q = 1:4
        ax = subplot(1, 4, q, 'Parent', fig); hold(ax, 'on');
        for rho = 1:2
            s  = R.(sprintf('%s_rho%d', vars{q}, rho));
            cv = reshape([s.cov_haps], 2, []).';
            es = reshape([s.esr],      2, []).';
            errorbar(ax, [s.val], cv(:, 1), cv(:, 2), '-o', 'Color', C(rho, :), ...
                     'MarkerFaceColor', C(rho, :), 'MarkerSize', 3.0, 'CapSize', 2.0);
            errorbar(ax, [s.val], 10.0 * es(:, 1), 10.0 * es(:, 2), '--s', 'Color', C(rho, :), ...
                     'MarkerFaceColor', [1 1 1], 'MarkerSize', 3.0, 'CapSize', 2.0);
        end
        ylim(ax, [0, 1.05]);
        st.apply_axes(ax);
        xlabel(ax, xl{q}, 'FontSize', st.label_size);
        if q == 1
            ylabel(ax, 'Metric Value (-)', 'FontSize', st.label_size);
            lgd = legend(ax, {'$\mathcal{P}_{\mathrm{cov}}^{\mathrm{HAPS}},\,\rho=1$', '$10\times\mathrm{ESR},\,\rho=1$', ...
                              '$\mathcal{P}_{\mathrm{cov}}^{\mathrm{HAPS}},\,\rho=2$', '$10\times\mathrm{ESR},\,\rho=2$'}, ...
                         'Location', 'southwest');
            st.style_legend(lgd);
        end
    end

    st.export(fig, fullfile(fig_dir, 'F08_channel_sensitivity'));
end

function plot_f09_temporal(R, fig_dir, st)
    fig = st.make_fig(3.4);
    C = st.colors;
    h1 = R.rho1.hours;
    h2 = R.rho2.hours;

    ax1 = subplot(2, 1, 1, 'Parent', fig);
    plot(ax1, [h1.hour], [h1.lam], '-k', 'LineWidth', st.line_width);
    xlim(ax1, [0, 23]);
    st.apply_axes(ax1);
    ylabel(ax1, 'Density $\lambda_\ell$ (veh/km)', 'FontSize', st.label_size);

    ax2 = subplot(2, 1, 2, 'Parent', fig); hold(ax2, 'on');
    F1 = reshape([h1.Fsleep], 2, []).';
    F2 = reshape([h2.Fsleep], 2, []).';
    errorbar(ax2, [h1.hour], F1(:, 1), F1(:, 2), '-o',  'Color', C(1, :), 'MarkerFaceColor', C(1, :), 'MarkerSize', 3.0, 'CapSize', 2.0);
    errorbar(ax2, [h2.hour], F2(:, 1), F2(:, 2), '--s', 'Color', C(2, :), 'MarkerFaceColor', C(2, :), 'MarkerSize', 3.0, 'CapSize', 2.0);
    xlim(ax2, [0, 23]); ylim(ax2, [0, 0.7]);
    st.apply_axes(ax2);
    xlabel(ax2, 'Hour of Day $t$ (h)', 'FontSize', st.label_size);
    ylabel(ax2, 'Sleep Fraction $F_{\mathrm{sleep}}$ (-)', 'FontSize', st.label_size);
    lgd = legend(ax2, {'$\rho = 1$', '$\rho = 2$'}, 'Location', 'northeast');
    st.style_legend(lgd);

    st.export(fig, fullfile(fig_dir, 'F09_diurnal_temporal'));
end

function plot_f10_rain(d, fig_dir, st)
    fig = st.make_fig();
    ax = axes(fig); hold(ax, 'on');
    C = st.colors; ls = st.styles;
    d_km = d.d_m / 1.0e3;
    labs = {'Clear sky', '$0.1\%$ exceedance', '$0.01\%$ exceedance'};

    for q = 1:3
        plot(ax, d_km, d.snr_db(:, q), ls{q}, 'Color', C(q, :), 'LineWidth', st.line_width);
    end
    plot(ax, [0, 25], [d.gamma_th_dB, d.gamma_th_dB], 'k:', 'LineWidth', 1.0);
    xlim(ax, [0, 25]);
    st.apply_axes(ax);
    xlabel(ax, 'Ground Range from Nadir $|p - x_{\mathrm{nadir}}|$ (km)', 'FontSize', st.label_size);
    ylabel(ax, 'Clear-Sky / Rain $\mathrm{SNR}$ (dB)', 'FontSize', st.label_size);
    lgd = legend(ax, [labs, {'Threshold $\gamma_{\mathrm{th}}$'}], 'Location', 'southwest');
    st.style_legend(lgd);

    st.export(fig, fullfile(fig_dir, 'F10_rain_snr_profile'));
end

function plot_f11_secdf(d, fig_dir, st)
    fig = st.make_fig();
    C = st.colors; ls = st.styles;
    cases = d.cases;
    labs = cell(numel(cases), 1);

    ax1 = subplot(1, 2, 1, 'Parent', fig); hold(ax1, 'on');
    ax2 = subplot(1, 2, 2, 'Parent', fig); hold(ax2, 'on');

    for q = 1:numel(cases)
        c = cases{q};
        labs{q} = sprintf('$S = %d,\\, K = %d$', c.S, c.K);
        F_se = (1:numel(c.se))'        / numel(c.se);
        F_rt = (1:numel(c.rate_Mbps))' / numel(c.rate_Mbps);
        ci = mod(q - 1, size(C, 1)) + 1;
        si = mod(q - 1, numel(ls))  + 1;

        stairs(ax1, c.se,        F_se, ls{si}, 'Color', C(ci, :), 'LineWidth', st.line_width);
        stairs(ax2, c.rate_Mbps, F_rt, ls{si}, 'Color', C(ci, :), 'LineWidth', st.line_width);
    end

    st.apply_axes(ax1);
    xlabel(ax1, 'Ergodic Spectral Efficiency $\mathrm{E}[\log_2(1+\gamma)]$ (bit/s/Hz)', 'FontSize', st.label_size);
    ylabel(ax1, 'Empirical CDF (-)', 'FontSize', st.label_size);
    lgd1 = legend(ax1, labs, 'Location', 'southeast');
    st.style_legend(lgd1);

    plot(ax2, [d.rho0_Mbps, d.rho0_Mbps], [0, 1], 'k:', 'LineWidth', 1.0);
    st.apply_axes(ax2);
    xlabel(ax2, 'Per-User Ergodic Rate $\bar{R}_{i,t}$ (Mbit/s)', 'FontSize', st.label_size);
    ylabel(ax2, 'Empirical CDF (-)', 'FontSize', st.label_size);
    lgd2 = legend(ax2, [labs; {'Demand $\rho_0 = 20$ Mbit/s'}], 'Location', 'southeast');
    st.style_legend(lgd2);

    st.export(fig, fullfile(fig_dir, 'F11_se_rate_cdf'));
end

function plot_f12_netenergy(R, fig_dir, st)
    rows = R.rows;
    fig = st.make_fig(2.8);
    ax = axes(fig); hold(ax, 'on');
    C = st.colors; mk = st.markers;
    Pb = [0, 5, 10, 15, 20];
    labs = cell(numel(rows), 1);
    h_leg = gobjects(numel(rows), 1);

    for q = 1:numel(rows)
        r = rows(q);
        ci = mod(q - 1, size(C, 1)) + 1;
        mi = mod(q - 1, numel(mk))  + 1;
        y_mu  = [r.esr(1), r.net_Pb5(1), r.net_Pb10(1), r.net_Pb15(1), r.net_Pb20(1)];
        y_ci  = [r.esr(2), r.net_Pb5(2), r.net_Pb10(2), r.net_Pb15(2), r.net_Pb20(2)];
        yn_mu = [r.net_Pb5_night(1), r.net_Pb10_night(1), r.net_Pb15_night(1), r.net_Pb20_night(1)];
        h_leg(q) = errorbar(ax, Pb, y_mu, y_ci, ['-' mk{mi}], 'Color', C(ci, :), ...
                            'MarkerFaceColor', C(ci, :), 'MarkerSize', st.marker_size, 'CapSize', 2.5);
        plot(ax, Pb(2:end), yn_mu, ':', 'Color', C(ci, :), 'LineWidth', 1.0);
        labs{q} = sprintf('$\\rho=%d$, %s ($\\varsigma=%.2f$)', r.rho, r.sleep, r.varsigma);
    end
    plot(ax, [0, 20], [0, 0], 'k-', 'LineWidth', 0.75);
    xlim(ax, [0, 20]);
    st.apply_axes(ax);
    xlabel(ax, 'Marginal Beam Power $P_{\mathrm{beam}}$ (W)', 'FontSize', st.label_size);
    ylabel(ax, 'Net Energy-Saving Ratio $\mathrm{ESR}_{\mathrm{net}}$ (-)', 'FontSize', st.label_size);
    lgd = legend(ax, h_leg, labs, 'Location', 'southwest');
    st.style_legend(lgd);

    st.export(fig, fullfile(fig_dir, 'F12_net_energy_breakeven'));
end

function plot_f13_sweep(R, fig_dir, st)
    rows = R.rows;
    fig = st.make_fig();
    C = st.colors; mk = st.markers;
    Ms = [20, 30, 40];

    for rho = 1:2
        ax = subplot(1, 2, rho, 'Parent', fig); hold(ax, 'on');
        labs = cell(1, 6);
        for q = 1:3
            s  = rows([rows.rho] == rho & [rows.M] == Ms(q));
            es = reshape([s.esr],          2, []).';
            nt = reshape([s.net_esr_Pb10], 2, []).';
            errorbar(ax, [s.lB], es(:, 1), es(:, 2), ['-' mk{q}], 'Color', C(q, :), ...
                     'MarkerFaceColor', C(q, :), 'MarkerSize', st.marker_size, 'CapSize', 2.0);
            errorbar(ax, [s.lB], nt(:, 1), nt(:, 2), ['--' mk{q}], 'Color', C(q, :), ...
                     'MarkerFaceColor', [1 1 1], 'MarkerSize', st.marker_size, 'CapSize', 2.0);
            labs{2*q - 1} = sprintf('$M=%d$ terrestrial', Ms(q));
            labs{2*q}     = sprintf('$M=%d$ net ($10$ W)', Ms(q));
        end
        plot(ax, [0.3, 0.7], [0, 0], 'k-', 'LineWidth', 0.75);
        xlim(ax, [0.28, 0.72]);
        st.apply_axes(ax);
        xlabel(ax, 'Minimum Active Fraction $l_B$ (-)', 'FontSize', st.label_size);
        if rho == 1
            ylabel(ax, 'Diurnal $\mathrm{ESR}$ (-)', 'FontSize', st.label_size);
            lgd = legend(ax, labs, 'Location', 'northeast');
            st.style_legend(lgd);
        end
    end

    st.export(fig, fullfile(fig_dir, 'F13_aperture_active_sweep'));
end

function plot_r2_figures(r2, fig_dir, st1, st2)
    % R2-1: Rain Pareto front
    fig1 = st2.make_fig(2.8);
    C = st2.colors;
    for rho = 1:2
        ax = subplot(1, 2, rho, 'Parent', fig1); hold(ax, 'on');
        X = r2.rain.(sprintf('rho%d', rho));
        labs  = cell(1, 3);
        h_leg = gobjects(1, 3);
        for si = 1:3
            s_cur = X.(sprintf('s%d', si));
            f  = s_cur.front;
            ca = arrayfun(@(q) q.cov_all(1), f);
            es = arrayfun(@(q) q.esr(1),     f);
            h_leg(si) = plot(ax, ca, es, '-o', 'Color', C(si, :), ...
                             'MarkerSize', 4.0, 'MarkerFaceColor', C(si, :));
            plot(ax, s_cur.clear_plan.cov_all(1), s_cur.clear_plan.esr(1), ...
                 'o', 'Color', C(si, :), 'MarkerSize', 6.0);
            if s_cur.rain_p == 0
                labs{si} = 'Clear sky';
            else
                labs{si} = sprintf('$%.2g\\%%$ exceedance', s_cur.rain_p);
            end
        end
        st2.apply_axes(ax);
        xlabel(ax, {'All-Vehicle Coverage Probability (-)', sprintf('(%s) $\\rho = %d$', char('a' + rho - 1), rho)}, ...
               'FontSize', st2.label_size);
        if rho == 1
            ylabel(ax, 'Terrestrial $\mathrm{ESR}$ (-)', 'FontSize', st2.label_size);
            lgd = legend(ax, h_leg, labs, 'Location', 'southwest');
            st2.style_legend(lgd);
        end
    end
    st2.export(fig1, fullfile(fig_dir, 'R2_01_rain_pareto_front'));

    % R2-2: Capacity margin eps sensitivity
    fig2 = st1.make_fig();
    ax = axes(fig2); hold(ax, 'on');
    for rho = 1:2
        X  = r2.eps.(sprintf('rho%d', rho));
        e  = [X.eps];
        es = reshape([X.esr],     2, []).';
        gp = reshape([X.gap_rel], 2, []).';
        errorbar(ax, e, es(:, 1), es(:, 2), '-o',  'Color', C(rho, :), 'MarkerFaceColor', C(rho, :), 'MarkerSize', st1.marker_size, 'CapSize', 2.0);
        errorbar(ax, e, gp(:, 1), gp(:, 2), '--s', 'Color', C(rho, :), 'MarkerFaceColor', [1 1 1],   'MarkerSize', st1.marker_size, 'CapSize', 2.0);
    end
    st1.apply_axes(ax);
    xlabel(ax, 'Capacity Margin $\epsilon$ (-)', 'FontSize', st1.label_size);
    ylabel(ax, '$\mathrm{ESR}$ (solid) / Relative Gap (dashed)', 'FontSize', st1.label_size);
    lgd = legend(ax, {'$\mathrm{ESR},\,\rho=1$', 'Gap, $\rho=1$', '$\mathrm{ESR},\,\rho=2$', 'Gap, $\rho=2$'}, ...
                 'Location', 'best');
    st1.style_legend(lgd);
    st1.export(fig2, fullfile(fig_dir, 'R2_02_capacity_margin'));

    % R2-3: Temporal hold violation comparison
    fig3 = st1.make_fig();
    tags = {'cert', 'cv', 'cert_hr'};
    labs = {'$\check{\mathcal{P}}$', 'CV', 'Hour-$\check{\mathcal{P}}$'};
    for rho = 1:2
        ax = subplot(1, 2, rho, 'Parent', fig3);
        Y = zeros(numel(tags), 2);
        for t = 1:numel(tags)
            q = r2.hold.(sprintf('rho%d', rho)).(tags{t});
            Y(t, :) = [q.snapshot.load_viol(1), q.held.load_viol(1)];
        end
        b = bar(ax, Y);
        b(1).FaceColor = C(1, :);
        b(2).FaceColor = C(2, :);
        set(ax, 'XTick', 1:numel(tags), 'XTickLabel', labs);
        ylim(ax, [0, 1.15]);
        st1.apply_axes(ax);
        text(ax, 0.5, 1.08, sprintf('(%s) $\\rho = %d$', char('a' + rho - 1), rho), ...
             'Interpreter', 'latex', 'FontSize', st1.label_size);
        if rho == 1
            ylabel(ax, 'C3 Violation Fraction (-)', 'FontSize', st1.label_size);
        else
            lgd = legend(ax, {'Snapshot', 'Held (1 h)'}, 'Location', 'north');
            st1.style_legend(lgd);
        end
    end
    st1.export(fig3, fullfile(fig_dir, 'R2_03_temporal_hold'));

    % R2-4: Payload DC power decomposition
    fig4 = st1.make_fig();
    ax = axes(fig4); hold(ax, 'on');
    ls = st1.styles; mk = st1.markers;
    X = r2.energy2.rho1;
    for b = 1:numel(X.p_bb)
        ci = mod(b - 1, size(C, 1)) + 1;
        si = mod(b - 1, numel(ls))  + 1;
        mi = mod(b - 1, numel(mk))  + 1;
        y_mu = squeeze(X.net_esr(:, b, 1, 1));
        y_ci = squeeze(X.net_esr(:, b, 1, 2));
        errorbar(ax, X.etaPA, y_mu, y_ci, [ls{si} mk{mi}], 'Color', C(ci, :), ...
                 'MarkerFaceColor', C(ci, :), 'MarkerSize', st1.marker_size, 'CapSize', 2.0);
    end
    plot(ax, [min(X.etaPA), max(X.etaPA)], [0, 0], 'k-', 'LineWidth', 0.75);
    st1.apply_axes(ax);
    xlabel(ax, 'Average PA Efficiency $\eta_{\mathrm{PA}}$ (-)', 'FontSize', st1.label_size);
    ylabel(ax, 'Net $\mathrm{ESR}_{\mathrm{net}}$ ($\rho=1,\, c_{\mathrm{cool}}=0$)', 'FontSize', st1.label_size);
    lgd = legend(ax, arrayfun(@(v) sprintf('$p_{\\mathrm{bb}} = %.1f$ W', v), X.p_bb, 'UniformOutput', false), ...
                 'Location', 'northwest');
    st1.style_legend(lgd);
    st1.export(fig4, fullfile(fig_dir, 'R2_04_payload_power'));
end
