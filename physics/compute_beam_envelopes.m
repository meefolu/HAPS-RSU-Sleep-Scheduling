function [K_check, K_hat] = compute_beam_envelopes(S, cfg)
%COMPUTE_BEAM_ENVELOPES  Beam-count envelope (analytical bounds) of Lemma 1, Eq. (9).
%
%   [K_check, K_hat] = compute_beam_envelopes(S, cfg) computes:
%     K_check(S) = ceil(sum of S smallest cell masses)
%     K_hat(S)   = floor(sum of S largest cell masses) + S
%   for sleep cardinality S in {0, ..., N}.

    validateattributes(S, {'numeric'}, {'scalar', 'integer', '>=', 0, '<=', cfg.geom.N});
    if S == 0
        K_check = 0;
        K_hat   = 0;
        return;
    end
    m_sorted = sort(compute_cell_masses(cfg));
    K_check = ceil(sum(m_sorted(1:S)) - 1.0e-12);
    K_hat   = floor(sum(m_sorted(end - S + 1:end))) + S;
end
