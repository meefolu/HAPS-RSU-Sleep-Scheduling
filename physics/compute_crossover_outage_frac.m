function [delta_c_array, delta_c_gauss] = compute_crossover_outage_frac(cfg, gamma_th_db)
%COMPUTE_CROSSOVER_OUTAGE_FRAC  Two-beam crossover outage fraction delta_c, Lemma 2 & Eq. (37).
%
%   [delta_c_array, delta_c_gauss] = compute_crossover_outage_frac(cfg, gamma_th_db)
%   computes the fraction delta_c of one beam spacing Theta_0 centred on the
%   crossover between two adjacent equal-power beams where the two-beam SIR
%   falls below gamma_th:
%     delta_c_array : exact value for the uniform rectangular array |AF|^2
%     delta_c_gauss : closed-form Gaussian proxy gamma_th[dB] / (40 ln2 / ln10)

    if nargin < 2 || isempty(gamma_th_db)
        gamma_th_db = cfg.radio.gamma_th_dB;
    end
    gamma_lin = 10.0 ^ (gamma_th_db / 10.0);
    Th0 = cfg.derived.Theta_0;
    M   = cfg.radio.M;

    x_grid = linspace(0.0, 0.5, 200001);
    sir_two_beam = compute_array_factor(x_grid * Th0, M) ./ ...
                   compute_array_factor((1.0 - x_grid) * Th0, M);
    idx_first = find(sir_two_beam < gamma_lin, 1, 'first');
    if isempty(idx_first)
        delta_c_array = 0.0;
    else
        x1 = x_grid(idx_first);
        delta_c_array = max(0.0, 1.0 - 2.0 * x1);
    end

    Xi_db = 40.0 * log(2.0) / log(10.0);
    delta_c_gauss = gamma_th_db / Xi_db;
end
