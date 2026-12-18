function stream_mgr = init_rng_streams(cfg)
%INIT_RNG_STREAMS  Create an isolated deterministic RandStream manager.
%
%   stream_mgr = init_rng_streams(cfg) constructs an MRG32k3a random stream
%   seeded from cfg.rng.master_seed. Stochastic functions select dedicated
%   substreams via stream_mgr.get(substream_id) without ever modifying
%   MATLAB's global RNG state.
%
%   Substream ID Allocation Map (collision-free across all experiments):
%     100 - 199       : Efficiency bounds eta_lo / eta_hi (Prop. 1); 110 + rho is
%                       shared by every part with the default clear-sky configuration
%     300 - 399       : Efficiency bounds of the aperture sweep, M = 20 and 30
%     200 - 299       : Cell coverage proxy (Round-2 rain rule)
%     1000 - 1999     : Deterministic/illustrative snapshots (Figs. 4, 11)
%     10000 - 19999   : Finite-tiling coverage bound trials (Fig. 5)
%     20000 - 29999   : Exact enumeration snapshots (Fig. 6)
%     30000 - 49999   : Density sweep snapshots (Fig. 7)
%     100000+         : Diurnal replication streams (day, hour, draw/eval)
%     500000+         : Round-2 hold & envelope robustness streams

    stream = RandStream(cfg.rng.generator, 'Seed', cfg.rng.master_seed);
    stream_mgr.master_seed = cfg.rng.master_seed;
    stream_mgr.generator   = cfg.rng.generator;
    stream_mgr.stream      = stream;
    stream_mgr.get         = @(substream_id) select_substream(stream, substream_id);
end

function s = select_substream(stream, substream_id)
    validateattributes(substream_id, {'numeric'}, {'scalar', 'integer', 'positive'});
    stream.Substream = double(substream_id);
    s = stream;
end
