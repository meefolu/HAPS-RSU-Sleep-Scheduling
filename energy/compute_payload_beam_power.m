function P_beam = compute_payload_beam_power(P_tx, eta_PA, p_bb, c_cool)
%COMPUTE_PAYLOAD_BEAM_POWER  Marginal DC power per active spot beam, Eq. (22) & Round-2 Sec. 3.6.
%
%   P_beam = compute_payload_beam_power(P_tx, eta_PA, p_bb, c_cool) evaluates
%     P_beam = (P_tx / eta_PA + p_bb) * (1 + c_cool)  [W].

    validateattributes(P_tx,   {'numeric'}, {'positive'});
    validateattributes(eta_PA, {'numeric'}, {'positive', '<=', 1.0});
    validateattributes(p_bb,   {'numeric'}, {'nonnegative'});
    validateattributes(c_cool, {'numeric'}, {'nonnegative'});
    P_beam = (P_tx ./ eta_PA + p_bb) .* (1.0 + c_cool);
end
