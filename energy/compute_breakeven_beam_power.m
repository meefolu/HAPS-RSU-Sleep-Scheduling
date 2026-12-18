function P_beam_star = compute_breakeven_beam_power(kappa_b, u_bar, cfg)
%COMPUTE_BREAKEVEN_BEAM_POWER  Analytical net-energy break-even threshold, Prop. 4 & Eq. (39).
%
%   P_beam_star = compute_breakeven_beam_power(kappa_b, u_bar, cfg) returns
%     P*_beam = (P0 * (1 - varsigma) + delta_p * P_max * u_bar) / kappa_b  [W].

    P0       = cfg.power.P0;
    varsigma = cfg.derived.varsigma;
    dp_Pmax  = cfg.power.delta_p * cfg.power.P_max;
    P_beam_star = (P0 * (1.0 - varsigma) + dp_Pmax * u_bar) ./ kappa_b;
end
