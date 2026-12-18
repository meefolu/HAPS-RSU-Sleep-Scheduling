function A_rain_db = compute_rain_loss_db(eps_rad, cfg)
%COMPUTE_RAIN_LOSS_DB  Slant-path rain attenuation (ITU-R P.618-13 & P.838-3), Eqs. (11)-(12).
%
%   A_rain_db = compute_rain_loss_db(eps_rad, cfg) computes rain attenuation [dB]
%   exceeded for cfg.channel.rain_p percent of an average year at elevation
%   angles eps_rad [rad] for circular polarisation at 28 GHz.
%   When cfg.channel.rain_p <= 0, returns zeros (clear-sky condition).

    A_rain_db = zeros(size(eps_rad));
    pp = cfg.channel.rain_p;
    if pp <= 0.0
        return;
    end

    % ITU-R P.838-3 regression coefficients at 28 GHz
    kH = 0.2051; aH = 0.9679;
    kV = 0.1964; aV = 0.9277;

    f_GHz = cfg.radio.fc / 1.0e9;
    dh_km = cfg.channel.hR_minus_hs_km;
    R001  = cfg.channel.R001;
    lat   = abs(cfg.channel.lat_deg);

    if lat < 36.0
        chi = 36.0 - lat;
        if pp < 1.0
            error('compute_rain_loss_db:LowLatitudeNotSupported', ...
                  'ITU-R P.618-13 Eq. (12) beta factor for |lat| < 36 deg and p < 1%% is not configured.');
        end
    else
        chi = 0.0;
    end
    beta = 0.0;

    % Circular polarisation (tilt angle tau = 45 deg => cos(2*tau) = 0)
    k_circ = 0.5 * (kH + kV);
    a_circ = (kH * aH + kV * aV) / (2.0 * k_circ);
    gamma_R = k_circ * (R001 ^ a_circ);

    for idx = 1:numel(eps_rad)
        th = max(eps_rad(idx), 1.0e-6);
        eps_deg = th * 180.0 / pi;
        sin_th = sin(th);
        cos_th = cos(th);

        L_s = dh_km / sin_th;
        L_G = L_s * cos_th;

        r001 = 1.0 / (1.0 + 0.78 * sqrt(L_G * gamma_R / f_GHz) - 0.38 * (1.0 - exp(-2.0 * L_G)));
        if L_G * r001 <= 0.0
            L_R = L_s;
        else
            zeta_deg = atan2(dh_km, L_G * r001) * 180.0 / pi;
            if zeta_deg > eps_deg
                L_R = L_G * r001 / cos_th;
            else
                L_R = L_s;
            end
        end

        nu001 = 1.0 / (1.0 + sqrt(sin_th) * (31.0 * (1.0 - exp(-eps_deg / (1.0 + chi))) * ...
                       sqrt(L_R * gamma_R) / (f_GHz ^ 2) - 0.45));
        A001 = gamma_R * L_R * nu001;
        if A001 <= 0.0
            A_rain_db(idx) = 0.0;
        else
            exponent = -(0.655 + 0.033 * log(pp) - 0.045 * log(A001) - beta * (1.0 - pp) * sin_th);
            A_rain_db(idx) = A001 * ((pp / 0.01) ^ exponent);
        end
    end
end
