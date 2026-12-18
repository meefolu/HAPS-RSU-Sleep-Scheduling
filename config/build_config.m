function cfg = build_config(varargin)
%BUILD_CONFIG  Single authoritative configuration factory for the HAPS-RSU simulation.
%
%   cfg = build_config() returns the nominal reference configuration defined in
%   Table 5 of the manuscript (ADHOC-D-26-03272).
%   cfg = build_config('radio.reuse', 2, 'radio.M', 30) overrides nested fields
%   using dot-separated paths and automatically recomputes all derived fields.
%
%   SI Units Convention:
%     - Distances / heights / wavelengths : metres [m]
%     - Frequencies / bandwidths          : Hertz [Hz]
%     - Angles                            : radians [rad] (suffix _deg for degrees)
%     - Powers                            : Watts [W] (suffix _dBm for dBm)
%     - Energies                          : Joules [J]
%     - Data rates / capacities           : bits per second [bit/s]
%     - Vehicle linear densities          : vehicles per kilometre [veh/km]
%     - Gains / losses / thresholds       : linear ratio (suffix _dB / _dBi for dB)

    % Physical constants (CODATA 2018 exact SI definitions)
    cfg.const.c0 = 299792458.0;          % Speed of light in vacuum [m/s]
    cfg.const.kB = 1.380649e-23;         % Boltzmann constant [J/K]

    % Geometry (Section 1.2, Table 5)
    cfg.geom.H     = 20.0e3;             % HAPS platform altitude above ground [m]
    cfg.geom.h_r   = 1.5;                % Vehicle antenna height above ground [m]
    cfg.geom.L     = 50.0e3;             % Rural corridor length [m]
    cfg.geom.N     = 25;                 % Number of uniformly spaced RSUs [-]
    cfg.geom.d_RSU = 2.0e3;              % Inter-RSU spacing [m]

    % Radio and phased-array payload (Section 2.1, Table 5)
    cfg.radio.fc          = 28.0e9;      % Carrier frequency [Hz]
    cfg.radio.B           = 200.0e6;     % Total system bandwidth [Hz]
    cfg.radio.M           = 40;          % Planar array dimension M x M [-]
    cfg.radio.g0          = pi;          % Per-element aperture directivity share [-] (Remark 1)
    cfg.radio.element_q   = 1.0;         % Projected-aperture cosine exponent q [-] (Eq. 5)
    cfg.radio.P_tx        = 1.0;         % Per-beam transmit power [W] (30 dBm)
    cfg.radio.G_rx_dBi    = 10.0;        % Vehicle receiver antenna gain [dBi]
    cfg.radio.NF_dB       = 7.0;         % Receiver noise figure [dB]
    cfg.radio.T0          = 290.0;       % Reference noise temperature [K]
    cfg.radio.gamma_th_dB = 2.80;        % Coverage SINR threshold [dB]
    cfg.radio.alpha       = 0.65;        % Link implementation efficiency factor [-]
    cfg.radio.reuse       = 1;           % Sub-band reuse factor rho [-]

    % Propagation and pointing channel model (Sections 2.3-2.6, Table 5)
    cfg.channel.kappa_dB       = 15.0;   % Rician K-factor [dB]
    cfg.channel.sigma_plat_deg = 0.20;   % Common-mode platform attitude jitter [deg]
    cfg.channel.sigma_cal_deg  = 0.05;   % Per-beam calibration residual jitter [deg]
    cfg.channel.Agas_zenith_dB = 0.30;   % Zenith gaseous attenuation (ITU-R P.676-12) [dB]
    cfg.channel.water_vapor_gm3 = 7.5;   % Surface water-vapour density [g/m^3]
    cfg.channel.rain_p         = 0.0;    % Annual rain exceedance percentage [%]; 0 = clear sky
    cfg.channel.R001           = 26.0;   % 0.01% exceedance rain rate [mm/h]
    cfg.channel.hR_minus_hs_km = 2.3;    % Rain height above station [km]
    cfg.channel.lat_deg        = 51.6;   % Site latitude [deg]
    cfg.channel.pointing_mode  = 'exact_direction_cosine'; % Eq. (13)-(14) exact model

    % Traffic and quality-of-service parameters (Sections 1.3 & 2.7, Table 5)
    cfg.traffic.rho0         = 20.0e6;   % Per-vehicle data rate requirement [bit/s]
    cfg.traffic.C_RSU        = 1.0e9;    % Peak terrestrial RSU capacity [bit/s]
    cfg.traffic.speed_mean_kmh = 90.0;   % Mean vehicle speed [km/h]
    cfg.traffic.speed_std_kmh  = 10.0;   % Vehicle speed standard deviation [km/h]
    cfg.traffic.speed_min_kmh  = 60.0;   % Minimum truncated vehicle speed [km/h]
    cfg.traffic.speed_max_kmh  = 130.0;  % Maximum truncated vehicle speed [km/h]

    % Terrestrial and airborne power model (Section 3.1, Table 5)
    cfg.power.P0           = 56.0;       % Active idle (micro-sleep) RSU power [W]
    cfg.power.delta_p      = 2.6;        % Load-dependent RSU power slope [-]
    cfg.power.P_max        = 6.3;        % RSU maximum RF transmit power [W]
    cfg.power.sleep_state  = 'light';    % 3GPP TR 38.864 sleep state: 'light' or 'deep'
    cfg.power.l_B          = 0.40;       % Minimum active RSU fraction [-]
    cfg.power.eta_PA       = 0.20;       % HAPS power amplifier efficiency [-]
    cfg.power.P_bf         = 5.0;        % Marginal digital beamforming power per beam [W]
    cfg.power.c_cool       = 0.0;        % Payload thermal cooling overhead fraction [-]
    cfg.power.eta_rt       = 0.85;       % Night-time battery round-trip efficiency [-]
    cfg.power.delta_t_s    = 3600.0;     % Scheduling snapshot interval [s] (1 hour)

    % Numerical evaluation and optimization settings (Section 5.1, Table 5)
    cfg.sim.N_MC            = 200;       % Monte Carlo fading/pointing realizations per snapshot
    cfg.sim.max_eval_veh    = 200;       % Maximum subsampled HAPS vehicles per snapshot
    cfg.sim.n_days          = 8;         % Independent diurnal replications
    cfg.sim.eta_npts_all    = 400;       % Grid points for lower efficiency bound eta_lo
    cfg.sim.eta_npts_nadir  = 200;       % Grid points for upper efficiency bound eta_hi
    cfg.sim.milp_max_time_s = 60.0;      % MILP solver wall-clock limit [s]
    cfg.sim.milp_rel_gap    = 0.0;       % MILP relative optimality gap tolerance
    cfg.sim.milp_abs_gap    = 0.0;       % MILP absolute optimality gap tolerance

    % Central random number generator seeds
    cfg.rng.generator       = 'mrg32k3a'; % Combined multiple recursive generator supporting substreams
    cfg.rng.master_seed     = 20261013;   % Master seed for all simulation streams

    % Apply any user-supplied overrides
    if mod(numel(varargin), 2) ~= 0
        error('build_config:InvalidArgs', 'Overrides must be provided as key-value pairs.');
    end
    for k = 1:2:numel(varargin)
        key = varargin{k};
        val = varargin{k + 1};
        cfg = set_nested_field(cfg, key, val);
    end

    % Compute and validate all derived parameters
    cfg = refresh_derived_config(cfg);
end

function cfg = set_nested_field(cfg, path_str, val)
    parts = strsplit(path_str, '.');
    if numel(parts) == 1
        error('build_config:TopLevelOverride', ...
              'Specify section.field (e.g., ''radio.reuse''), got ''%s''.', path_str);
    end
    s = struct('type', repmat({'.'}, 1, numel(parts)), 'subs', parts);
    try
        % Verify path exists before setting to prevent silent typos
        builtin('subsref', cfg, s);
    catch
        error('build_config:UnknownField', 'Unknown configuration path ''%s''.', path_str);
    end
    cfg = builtin('subsasgn', cfg, s, val);
end

function cfg = refresh_derived_config(cfg)
    % Validate primary inputs
    validateattributes(cfg.geom.H,     {'numeric'}, {'scalar', 'positive'});
    validateattributes(cfg.geom.h_r,   {'numeric'}, {'scalar', 'nonnegative', '<', cfg.geom.H});
    validateattributes(cfg.geom.L,     {'numeric'}, {'scalar', 'positive'});
    validateattributes(cfg.geom.N,     {'numeric'}, {'scalar', 'integer', 'positive'});
    validateattributes(cfg.geom.d_RSU, {'numeric'}, {'scalar', 'positive'});
    if abs(cfg.geom.L - cfg.geom.N * cfg.geom.d_RSU) > 1e-6
        error('build_config:GeometryMismatch', ...
              'Corridor length L (%.3f m) must equal N * d_RSU (%.3f m).', ...
              cfg.geom.L, cfg.geom.N * cfg.geom.d_RSU);
    end

    validateattributes(cfg.radio.M,     {'numeric'}, {'scalar', 'integer', 'positive'});
    validateattributes(cfg.radio.reuse, {'numeric'}, {'scalar', 'integer', 'positive'});
    validateattributes(cfg.radio.alpha, {'numeric'}, {'scalar', 'positive', '<=', 1});
    validateattributes(cfg.power.l_B,   {'numeric'}, {'scalar', '>=', 0, '<=', 1});
    validateattributes(cfg.channel.rain_p, {'numeric'}, {'scalar', '>=', 0, '<', 100});
    if cfg.radio.g0 > pi + 1e-12
        error('build_config:ApertureLimit', 'Remark 1 requires element gain g0 <= pi.');
    end

    % Derived geometry
    d.H_e     = cfg.geom.H - cfg.geom.h_r;       % Effective platform height above vehicle antenna [m]
    d.x_nadir = 0.5 * cfg.geom.L;                % Along-corridor nadir coordinate [m]
    d.R_RSU   = 0.5 * cfg.geom.d_RSU;            % Nominal single-RSU cell radius [m]

    % Derived radio & link parameters
    d.lambda       = cfg.const.c0 / cfg.radio.fc;                   % Wavelength [m]
    d.G_max        = (cfg.radio.M ^ 2) * cfg.radio.g0;              % Boresight array gain [linear]
    d.Theta_0      = 0.886 * 2.0 / cfg.radio.M;                     % -3 dB beamwidth in direction cosine u [-]
    d.gamma_th_lin = 10.0 ^ (cfg.radio.gamma_th_dB / 10.0);         % Linear SINR threshold [-]
    d.G_rx_lin     = 10.0 ^ (cfg.radio.G_rx_dBi / 10.0);            % Linear vehicle Rx gain [-]
    d.NF_lin       = 10.0 ^ (cfg.radio.NF_dB / 10.0);               % Linear noise figure [-]
    d.N0B          = cfg.const.kB * cfg.radio.T0 * d.NF_lin * cfg.radio.B; % Full-band noise power [W]
    d.kappa_lin    = 10.0 ^ (cfg.channel.kappa_dB / 10.0);          % Linear Rician K-factor [-]
    d.sigma_plat_rad = cfg.channel.sigma_plat_deg * pi / 180.0;     % Platform attitude jitter [rad]
    d.sigma_cal_rad  = cfg.channel.sigma_cal_deg  * pi / 180.0;     % Per-beam calibration jitter [rad]

    % Derived QoS & capacity limits (Eqs. 2, 18)
    d.n_max = floor(cfg.radio.alpha * (cfg.radio.B / cfg.radio.reuse) * ...
                    log2(1.0 + d.gamma_th_lin) / cfg.traffic.rho0);
    d.V_sat_RSU = floor(cfg.traffic.C_RSU / cfg.traffic.rho0);
    d.S_max = cfg.geom.N - ceil(cfg.geom.N * cfg.power.l_B);

    % Derived 3GPP TR 38.864 sleep-state & power parameters (Section 3.1)
    switch lower(cfg.power.sleep_state)
        case 'light'
            d.varsigma = 2.1 / 3.0;
            rel_E_tr   = 1.088;
            d.T_tr_s   = 0.64;
        case 'deep'
            d.varsigma = 1.0 / 3.0;
            rel_E_tr   = 17.0;
            d.T_tr_s   = 10.0;
        otherwise
            error('build_config:InvalidSleepState', ...
                  'sleep_state must be ''light'' or ''deep'', got ''%s''.', cfg.power.sleep_state);
    end
    d.P_sl   = d.varsigma * cfg.power.P0;
    d.E_tr   = (rel_E_tr / 3.0) * cfg.power.P0;
    d.P_beam = (cfg.radio.P_tx / cfg.power.eta_PA + cfg.power.P_bf) * (1.0 + cfg.power.c_cool);

    % Physical consistency check: array factor at half-power point Theta_0 / 2
    af_half = (sin(cfg.radio.M * pi * (d.Theta_0 / 2.0) / 2.0) / ...
              (cfg.radio.M * sin(pi * (d.Theta_0 / 2.0) / 2.0))) ^ 2;
    if abs(af_half - 0.5) > 2.0e-3
        error('build_config:HPBWCheckFailed', ...
              'Array factor at Theta_0/2 is %.6f (expected 0.500).', af_half);
    end

    cfg.derived = d;
end
