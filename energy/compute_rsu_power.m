function P_rsu = compute_rsu_power(x_active, r_carried, cfg)
%COMPUTE_RSU_POWER  Instantaneous terrestrial RSU power consumption, Eq. (20).
%
%   P_rsu = compute_rsu_power(x_active, r_carried, cfg) returns an N x 1 vector
%   of RSU power [W]: P0 + delta_p * P_max * (r_i / C_RSU) when active (x_i = 1),
%   and P_sl when sleeping (x_i = 0).

    x_col = double(x_active(:));
    r_col = r_carried(:);
    P_rsu = repmat(cfg.derived.P_sl, size(x_col));
    is_on = x_col > 0.5;
    P_rsu(is_on) = cfg.power.P0 + cfg.power.delta_p * cfg.power.P_max .* ...
                   (r_col(is_on) / cfg.traffic.C_RSU);
end
