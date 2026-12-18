function G = compute_antenna_gain(du, dv, cos_theta_eff, cfg)
%COMPUTE_ANTENNA_GAIN  Composite directional array power gain, Eq. (5).
%
%   G = compute_antenna_gain(du, dv, cos_theta_eff, cfg) evaluates
%     G(theta^eff, phi^eff) = G_max * cos^q(theta^eff) * |AF(du, dv)|^2
%   where G_max = M^2 * g0 and q = cfg.radio.element_q (q = 1 per Remark 1).

    M = cfg.radio.M;
    q = cfg.radio.element_q;
    cos_pos = max(cos_theta_eff, 0.0);
    G = cfg.derived.G_max .* (cos_pos .^ q) .* ...
        compute_array_factor(du, M) .* compute_array_factor(dv, M);
end
