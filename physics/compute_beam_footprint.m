function [w_m, du_dp, nu_per_m] = compute_beam_footprint(pos_along, cfg)
%COMPUTE_BEAM_FOOTPRINT  Along-corridor -3 dB beam footprint and Jacobian, Eqs. (6)-(7).
%
%   [w_m, du_dp, nu_per_m] = compute_beam_footprint(pos_along, cfg) computes:
%     w_m      : along-corridor -3 dB footprint width H_e * Theta_0 / cos^3(theta) [m]
%     du_dp    : direction-cosine Jacobian cos^3(theta) / H_e [1/m]
%     nu_per_m : beam demand density 1 / w_m [beams/m]

    [~, theta] = compute_geometry(pos_along, cfg);
    cos3 = cos(theta) .^ 3;
    He   = cfg.derived.H_e;
    Th0  = cfg.derived.Theta_0;

    w_m      = (He * Th0) ./ cos3;
    du_dp    = cos3 ./ He;
    nu_per_m = 1.0 ./ w_m;
end
