function [L_total_db, fspl_db, A_gas_db, A_rain_db] = compute_path_loss_db(pos_along, cfg, pos_cross)
%COMPUTE_PATH_LOSS_DB  Total large-scale slant-path propagation loss, Eq. (10).
%
%   [L_total_db, fspl_db, A_gas_db, A_rain_db] = compute_path_loss_db(pos_along, cfg)
%   computes L(s) = (4*pi*s/lambda)^2 * 10^((A_gas + A_rain)/10) in dB.

    if nargin < 3
        pos_cross = [];
    end
    [s, ~, eps_rad] = compute_geometry(pos_along, cfg, pos_cross);
    fspl_db   = 20.0 * log10(4.0 * pi * s / cfg.derived.lambda);
    A_gas_db  = compute_gaseous_loss_db(eps_rad, cfg);
    A_rain_db = compute_rain_loss_db(eps_rad, cfg);
    L_total_db = fspl_db + A_gas_db + A_rain_db;
end
