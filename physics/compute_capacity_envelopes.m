function [C_check, C_hat] = compute_capacity_envelopes(cfg, eta_lo, eta_hi)
%COMPUTE_CAPACITY_ENVELOPES  Capacity envelopes (empirical bracket) of Proposition 1, Eq. (29).
%
%   [C_check, C_hat] = compute_capacity_envelopes(cfg, eta_lo, eta_hi) returns
%   (S_max + 1) x 1 column vectors indexed by S + 1 (entry 1 is S = 0):
%     C_check(S + 1) = alpha * (B / rho) * K_check(S) * eta_lo
%     C_hat(S + 1)   = alpha * (B / rho) * K_hat(S)   * eta_hi

    S_max = cfg.derived.S_max;
    C_check = zeros(S_max + 1, 1);
    C_hat   = zeros(S_max + 1, 1);
    bw_eff  = cfg.radio.alpha * (cfg.radio.B / cfg.radio.reuse);

    for S = 1:S_max
        [Kc, Kh] = compute_beam_envelopes(S, cfg);
        C_check(S + 1) = bw_eff * Kc * eta_lo;
        C_hat(S + 1)   = bw_eff * Kh * eta_hi;
    end
end
