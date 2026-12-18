function A_gas_db = compute_gaseous_loss_db(eps_rad, cfg)
%COMPUTE_GASEOUS_LOSS_DB  Slant-path gaseous attenuation (ITU-R P.676-12), Sec. 2.4.
%
%   A_gas_db = compute_gaseous_loss_db(eps_rad, cfg) evaluates the slant-path
%   oxygen and water-vapour attenuation via the cosecant scaling law
%     A_gas(eps) = A_gas_zenith / sin(eps)   [dB].

    sin_eps = max(sin(eps_rad), 1.0e-6);
    A_gas_db = cfg.channel.Agas_zenith_dB ./ sin_eps;
end
